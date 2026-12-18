# Qnowledge (`zm.qnowledge`)

Standalone Omarchy shell plugin for **Qnowledge**, featuring a bar indicator (`assets/knowledge_line.svg`) and a floating panel.

## Install

### Option A: Symlink from local repo (recommended for development)

```sh
git clone https://github.com/zmata535-dev/qnowledge.git ~/Work/qnowledge
mkdir -p ~/.config/omarchy/plugins
ln -s ~/Work/qnowledge ~/.config/omarchy/plugins/zm.qnowledge
omarchy-shell shell rescanPlugins
omarchy plugin enable zm.qnowledge
omarchy bar put zm.qnowledge --section right
```

### Option B: Copy into Omarchy plugins directory

```sh
git clone https://github.com/zmata535-dev/qnowledge.git ~/Work/qnowledge
mkdir -p ~/.config/omarchy/plugins/zm.qnowledge
cp -r ~/Work/qnowledge/assets ~/Work/qnowledge/BarWidget.qml ~/Work/qnowledge/Qnowledge.qml ~/Work/qnowledge/Service.qml ~/Work/qnowledge/ShellButton.qml ~/Work/qnowledge/ShellToolTip.qml ~/Work/qnowledge/manifest.json ~/Work/qnowledge/qmldir ~/.config/omarchy/plugins/zm.qnowledge/
omarchy-shell shell rescanPlugins
omarchy plugin enable zm.qnowledge
omarchy bar put zm.qnowledge --section right
```

## Update

If symlinked:

```sh
git -C ~/Work/qnowledge pull
omarchy-shell shell rescanPlugins
```

If copied:

```sh
git -C ~/Work/qnowledge pull
cp -r ~/Work/qnowledge/assets ~/Work/qnowledge/BarWidget.qml ~/Work/qnowledge/Qnowledge.qml ~/Work/qnowledge/Service.qml ~/Work/qnowledge/ShellButton.qml ~/Work/qnowledge/ShellToolTip.qml ~/Work/qnowledge/manifest.json ~/Work/qnowledge/qmldir ~/.config/omarchy/plugins/zm.qnowledge/
omarchy-shell shell rescanPlugins
```

## IPC

```sh
omarchy-shell zm.qnowledge toggle
omarchy-shell zm.qnowledge open
omarchy-shell zm.qnowledge close
omarchy-shell zm.qnowledge toggleSide
```
