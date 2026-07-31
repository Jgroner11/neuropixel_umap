from datetime import datetime

import pandas as pd
import umap
from plotly import graph_objects as go

spikes = pd.read_csv('data/binned_spikes.csv', header=None).to_numpy().T  # (n_bins, n_units)
zone_labels = pd.read_csv('data/zone_labels.csv', header=None).to_numpy().ravel().astype(int)

umap_data = umap.UMAP(
    n_neighbors=100,
    n_components=3,
    min_dist=0.1,
    n_jobs=-1,
    metric='correlation'
).fit(spikes)

embedding = umap_data.embedding_

# Each patch (ports 1-2, 3-4, 5-6, 7-8) gets a light/dark pair of the same hue
zone_colors = {
    0: 'gray',
    1: '#9ecae1',  # light blue
    2: '#08519c',  # dark blue
    3: '#fdae6b',  # light orange
    4: '#a63603',  # dark orange
    5: '#a1d99b',  # light green
    6: '#006d2c',  # dark green
    7: '#bcbddc',  # light purple
    8: '#54278f',  # dark purple
}


fig = go.Figure(go.Scatter3d(
    x=embedding[:, 0],
    y=embedding[:, 1],
    z=embedding[:, 2],
    mode='markers',
    marker=dict(size=2, color=[zone_colors[z] for z in zone_labels]),
    showlegend=False,
))

# Dummy point per zone so Plotly auto-generates a legend
for zone, color in zone_colors.items():
    fig.add_trace(go.Scatter3d(
        x=[None], y=[None], z=[None],
        mode='markers',
        marker=dict(size=6, color=color),
        name="No zone" if zone == 0 else f"Zone {zone}",
    ))

timestamp = datetime.now().strftime('%Y%m%d_%H%M%S')
fig.write_html(f'figures/umap_embedding_{timestamp}.html')
