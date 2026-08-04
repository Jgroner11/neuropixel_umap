from datetime import datetime

import pandas as pd
import umap
from plotly import graph_objects as go

coloring = 'outcome'  # 'patch', 'port', or 'outcome'

if coloring == 'patch':
    labels = pd.read_csv('data/patch_labels.csv', header=None).to_numpy().ravel().astype(int)
    label_colors = {
        1: '#CC4054',
        2: '#3373CC',
        3: '#409959',
        4: '#8C66B3',
    }
    label_names = {p: f"Patch {p}" for p in label_colors}
elif coloring == 'port':
    labels = pd.read_csv('data/port_labels.csv', header=None).to_numpy().ravel().astype(int)
    label_colors = {
        0: 'gray',
        1: '#CC4054',
        2: '#FF8C80',
        3: '#3373CC',
        4: '#8CBFFF',
        5: '#409959',
        6: '#A6CC8C',
        7: '#8C66B3',
        8: '#E699D9',
    }
    label_names = {p: ("No port" if p == 0 else f"Port {p}") for p in label_colors}
elif coloring == 'outcome':
    labels = pd.read_csv('data/outcome_labels.csv', header=None).to_numpy().ravel().astype(int)
    label_colors = {
        0: 'gray',
        1: 'green',
        2: 'red',
    }
    label_names = {
        0: 'Other trials',
        1: 'Final block, correct patch',
        2: 'Final block, wrong patch',
    }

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
