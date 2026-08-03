from datetime import datetime

import pandas as pd
import umap
from plotly import graph_objects as go

coloring = 'block'  # 'block' or 'port'

if coloring == 'block':
    labels = pd.read_csv('data/block_labels.csv', header=None).to_numpy().ravel().astype(int)
    label_colors = {
        1: '#1f77b4',  # blue
        2: '#ff7f0e',  # orange
        3: '#2ca02c',  # green
        4: '#d62728',  # red
    }
    label_names = {b: f"Block {b}" for b in label_colors}
elif coloring == 'port':
    labels = pd.read_csv('data/port_labels.csv', header=None).to_numpy().ravel().astype(int)
    label_colors = {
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
    label_names = {p: ("No port" if p == 0 else f"Port {p}") for p in label_colors}

point_colors = [label_colors[label] for label in labels]

spikes = pd.read_csv('data/binned_spikes.csv', header=None).to_numpy().T  # (n_bins, n_units)

embedding = umap.UMAP(
    n_neighbors=40,
    n_components=3,
    min_dist=0.1,
    n_jobs=-1,
    metric='correlation'
).fit_transform(spikes)

fig = go.Figure(go.Scatter3d(
    x=embedding[:, 0],
    y=embedding[:, 1],
    z=embedding[:, 2],
    mode='markers',
    marker=dict(size=2, color=point_colors),
    showlegend=False,
))

# Dummy point per label so Plotly auto-generates a legend
for label, color in label_colors.items():
    fig.add_trace(go.Scatter3d(
        x=[None], y=[None], z=[None],
        mode='markers',
        marker=dict(size=6, color=color),
        name=label_names[label],
    ))

timestamp = datetime.now().strftime('%Y%m%d_%H%M%S')
fig.write_html(f'figures/umap_embedding_{timestamp}.html')
