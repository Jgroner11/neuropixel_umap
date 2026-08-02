from datetime import datetime

import pandas as pd
import umap
from plotly import graph_objects as go
from plotly.subplots import make_subplots

spikes = pd.read_csv('data/binned_spikes.csv', header=None).to_numpy().T  # (n_bins, n_units)
zone_labels = pd.read_csv('data/zone_labels.csv', header=None).to_numpy().ravel().astype(int)

min_dist_values = [0.0, 0.25, 0.8]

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
point_colors = [zone_colors[z] for z in zone_labels]

fig = make_subplots(
    rows=1, cols=len(min_dist_values),
    specs=[[{'type': 'scene'}] * len(min_dist_values)],
    subplot_titles=[f'min_dist={d}' for d in min_dist_values],
)

for i, min_dist in enumerate(min_dist_values):
    embedding = umap.UMAP(
        n_neighbors=100,
        n_components=3,
        min_dist=min_dist,
        n_jobs=-1,
        metric='correlation'
    ).fit_transform(spikes)

    fig.add_trace(
        go.Scatter3d(
            x=embedding[:, 0],
            y=embedding[:, 1],
            z=embedding[:, 2],
            mode='markers',
            marker=dict(size=2, color=point_colors),
            showlegend=False,
        ),
        row=1, col=i + 1,
    )

# Dummy point per zone so Plotly auto-generates a shared legend
for zone, color in zone_colors.items():
    fig.add_trace(
        go.Scatter3d(
            x=[None], y=[None], z=[None],
            mode='markers',
            marker=dict(size=6, color=color),
            name="No zone" if zone == 0 else f"Zone {zone}",
        ),
        row=1, col=1,
    )

timestamp = datetime.now().strftime('%Y%m%d_%H%M%S')
fig.write_html(f'figures/umap_min_dist_sweep_{timestamp}.html')
