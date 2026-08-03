from datetime import datetime

import pandas as pd
import umap
from plotly import graph_objects as go
from plotly.subplots import make_subplots

spikes = pd.read_csv('data/binned_spikes.csv', header=None).to_numpy().T  # (n_bins, n_units)

threshold_values = [1, 5, 10]

port_colors = {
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

# Same embedding for every panel - the threshold sweep only changes the
# labeling/coloring, not the spike data itself
embedding = umap.UMAP(
    n_neighbors=40,
    n_components=3,
    min_dist=0.1,
    n_jobs=-1,
    metric='correlation'
).fit_transform(spikes)

fig = make_subplots(
    rows=1, cols=len(threshold_values),
    specs=[[{'type': 'scene'}] * len(threshold_values)],
    subplot_titles=[f'threshold={t}' for t in threshold_values],
)

for i, threshold in enumerate(threshold_values):
    port_labels = pd.read_csv(f'data/port_labels_threshold_{threshold}.csv', header=None).to_numpy().ravel().astype(int)
    point_colors = [port_colors[p] for p in port_labels]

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

# Dummy point per port so Plotly auto-generates a shared legend
for port, color in port_colors.items():
    fig.add_trace(
        go.Scatter3d(
            x=[None], y=[None], z=[None],
            mode='markers',
            marker=dict(size=6, color=color),
            name=("No port" if port == 0 else f"Port {port}"),
        ),
        row=1, col=1,
    )

timestamp = datetime.now().strftime('%Y%m%d_%H%M%S')
fig.write_html(f'figures/threshold_sweep_{timestamp}.html')
