import os
import getpass
import pandas as pd
import psycopg2
import plotly.express as px
import gradio as gr

PASSWORD = os.environ.get('PHARMABI_DB_PASSWORD') or getpass.getpass('Mot de passe PostgreSQL : ')

def query(sql):
    with psycopg2.connect(host='localhost', port=5433, dbname='dw_pharmaceutique', user='postgres', password=PASSWORD, connect_timeout=8, options='-c default_transaction_read_only=on') as conn:
        with conn.cursor() as cur:
            cur.execute(sql)
            return pd.DataFrame(cur.fetchall(), columns=[c.name for c in cur.description])

DATA = query('''SELECT f.*, p.nom_produit, p.duree_conservation, t.date_mois, t.annee FROM public.fait_stock_vente f JOIN public.dim_produit p USING(id_produit) JOIN public.dim_temps t USING(id_temps)''')
GOALS = query('''SELECT o.id_produit, t.annee, o.objectif_unites FROM public.fait_objectif o JOIN public.dim_temps t USING(id_temps)''')
for col in ['chiffre_affaires','cout_stockage','couverture_stock','seuil_commande','stock_securite','niveau_stock','quantite_vendue','rupture','duree_conservation']:
    DATA[col] = pd.to_numeric(DATA[col], errors='coerce')
GOALS['objectif_unites'] = pd.to_numeric(GOALS['objectif_unites'], errors='coerce')
DATA['date_mois'] = pd.to_datetime(DATA['date_mois'])

def fmt(n, digits=0):
    return f'{n:,.{digits}f}'.replace(',', ' ').replace('.', ',')

def cards(items):
    return '<div class="kpis">' + ''.join(f'<div class="kpi"><small>{label}</small><strong>{value}</strong></div>' for label,value in items) + '</div>'

def style(fig):
    fig.update_layout(template='plotly_white', margin=dict(l=25,r=25,t=45,b=35), height=340, font=dict(color='#164e63'), legend_title_text='')
    return fig

def refresh(year, product):
    d=DATA.copy(); g=GOALS.copy()
    if year != 'Toutes':
        d=d[d.annee==int(year)]; g=g[g.annee==int(year)]
    if product != 'Tous':
        d=d[d.id_produit==product]; g=g[g.id_produit==product]
    latest=d[d.date_mois==d.date_mois.max()].copy()
    period=latest.date_mois.max().strftime('%m/%Y') if not latest.empty else '—'
    n=len(d); r=d.rupture.sum(); attention=d.etat_stock.isin(['Rupture','Critique','A reapprovisionner']).sum()
    states=d.groupby('etat_stock',as_index=False).size()
    monthly=d.groupby('date_mois',as_index=False).agg(Stock=('niveau_stock','sum'),Ventes=('quantite_vendue','sum'),CA=('chiffre_affaires','sum'),Couts=('cout_stockage','sum'),Ruptures=('rupture','mean'))
    monthly['Ruptures']*=100
    alerts=latest[latest.etat_stock.isin(['Rupture','Critique','A reapprovisionner'])].sort_values('niveau_stock')
    excess=latest[latest.niveau_stock>2*latest.seuil_commande].sort_values('cout_stockage',ascending=False)
    expiry=latest[(latest.niveau_stock>0)&(latest.couverture_stock>latest.duree_conservation)]
    annual=d.groupby('annee',as_index=False).quantite_vendue.sum().merge(g.groupby('annee',as_index=False).objectif_unites.sum(),on='annee',how='left')
    annual['annee']=annual.annee.astype(str)
    annual=annual.rename(columns={'quantite_vendue':'Ventes','objectif_unites':'Objectifs'})
    target=g.objectif_unites.sum(); sales=d.quantite_vendue.sum()
    top=d.groupby('nom_produit',as_index=False).quantite_vendue.sum().nlargest(10,'quantite_vendue').sort_values('quantite_vendue')
    def table(frame,cols): return frame[cols].reset_index(drop=True).round(2)
    return (
        cards([('Produits',fmt(d.id_produit.nunique())),('Stocks nuls',fmt(r)),('Taux de stock nul',fmt(100*r/n if n else 0,2)+' %'),('Observations à surveiller',fmt(100*attention/n if n else 0,2)+' %')]),
        style(px.pie(states,names='etat_stock',values='size',hole=.55,title='États du stock',color='etat_stock',color_discrete_map={'Suffisant':'#70B58B','A reapprovisionner':'#EAC34F','Critique':'#ED9855','Rupture':'#D95353'})),
        style(px.line(monthly,x='date_mois',y='Stock',markers=True,title='Évolution mensuelle du stock')),
        style(px.line(monthly,x='date_mois',y='Ruptures',markers=True,title='Taux de stock nul (%)',color_discrete_sequence=['#D95353'])),
        f'### Alertes de réapprovisionnement — {period}',
        table(alerts,['nom_produit','niveau_stock','stock_securite','seuil_commande','etat_stock']),
        cards([('Unités vendues',fmt(sales)),('CA estimé (M PLN)',fmt(d.chiffre_affaires.sum()/1e6,2)),('Objectifs réalisés',fmt(100*sales/target,2)+' %' if target else '—')]),
        style(px.bar(annual,x='annee',y=['Ventes','Objectifs'],barmode='group',title='Ventes réalisées vs objectifs annuels')),
        style(px.line(monthly,x='date_mois',y='Ventes',markers=True,title='Évolution mensuelle des ventes')),
        style(px.bar(top,x='quantite_vendue',y='nom_produit',orientation='h',title='Top 10 des produits vendus')),
        cards([('Coûts estimés (M PLN)',fmt(d.cout_stockage.sum()/1e6,2)),('Surstocks — '+period,fmt(len(excess))),('Risques potentiels — '+period,fmt(len(expiry)))]),
        style(px.line(monthly,x='date_mois',y='Couts',markers=True,title='Évolution des coûts (PLN)')),
        table(excess,['nom_produit','niveau_stock','seuil_commande','cout_stockage']),
        table(expiry,['nom_produit','niveau_stock','couverture_stock','duree_conservation'])
    )

CSS=''' .gradio-container {max-width:1400px!important;margin:auto!important;} .kpis{display:flex;flex-wrap:wrap;gap:14px;margin:12px 0}.kpi{flex:1;min-width:150px;padding:20px;background:#edf7f7;border:1px solid #cde2e5;border-radius:12px;color:#164e63}.kpi small{display:block;font-size:14px}.kpi strong{display:block;font-size:28px;margin-top:8px} '''
with gr.Blocks(title='PharmaBI') as demo:
    gr.Markdown('# PharmaBI — Pilotage décisionnel\nDonnées pharmaceutiques | PostgreSQL | 2023–2025')
    with gr.Row():
        year=gr.Dropdown(['Toutes']+sorted(DATA.annee.astype(str).unique().tolist()),value='Toutes',label='Année')
        product=gr.Dropdown(['Tous']+sorted(DATA.id_produit.unique().tolist()),value='Tous',label='Produit')
    with gr.Tab('Stocks et ruptures'):
        k1=gr.HTML()
        with gr.Row(): a=gr.Plot(); b=gr.Plot()
        c=gr.Plot(); h=gr.Markdown(); t1=gr.Dataframe(interactive=False)
    with gr.Tab('Performance commerciale'):
        k2=gr.HTML()
        with gr.Row(): e=gr.Plot(); f=gr.Plot()
        j=gr.Plot()
    with gr.Tab('Coûts et risques'):
        k3=gr.HTML(); l=gr.Plot()
        gr.Markdown('### Produits en surstock — dernier mois de la sélection\nRègle : stock supérieur à deux fois le seuil de commande.')
        t2=gr.Dataframe(interactive=False)
        gr.Markdown('### Risques potentiels de péremption\nIndicateur fondé sur la couverture et la durée de conservation, sans dates de péremption réelles.')
        t3=gr.Dataframe(interactive=False)
    outputs=[k1,a,b,c,h,t1,k2,e,f,j,k3,l,t2,t3]
    demo.load(refresh,[year,product],outputs)
    year.change(refresh,[year,product],outputs)
    product.change(refresh,[year,product],outputs)

if __name__=='__main__':
    import inspect
    kwargs={'server_name':'127.0.0.1','server_port':7860,'inbrowser':True,'share':False}
    if 'css' in inspect.signature(demo.launch).parameters:
        kwargs['css']=CSS
    demo.launch(**kwargs)
