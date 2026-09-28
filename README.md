# Silas Game

A cartoon 3D platformer and kart racer starring Pip Sprocket the raccoon, built for Silas. See [docs/DEV_PLAN.md](docs/DEV_PLAN.md) for the plan and milestones.

## Requirements

- [Godot 4.7](https://godotengine.org/) (standard edition, not .NET)
- [Git LFS](https://git-lfs.com/): run `git lfs install` once before cloning
- An Xbox-compatible controller (recommended)

## Getting started

1. Clone the repo (Git LFS pulls the binary assets automatically).
2. Open Godot, choose **Import**, and select `project.godot`.

## Project layout

| Folder | Contents |
|---|---|
| `player/` | Pip's on-foot controller, camera, and scenes |
| `kart/` | Kart controller, camera, and scenes |
| `world/` | Hub, zones, race tracks, and level pieces |
| `ui/` | Menus and HUD |
| `common/` | Shared scripts and utilities |
| `assets/` | Models, textures, audio, and materials |
| `docs/` | Design and planning docs |

Scenes (`.tscn`) and their scripts (`.gd`) live together in feature folders. Binary assets (`.glb`, `.png`, `.wav`, and similar) are stored with Git LFS; see `.gitattributes`.
