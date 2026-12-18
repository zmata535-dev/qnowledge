# Qnowledge (`zm.qnowledge`)

Standalone Omarchy shell plugin for **Qnowledge**, featuring a bar indicator (`assets/knowledge_line.svg`) and a floating panel with a scientific calculator, dictionary lookup, weather, and web search tools.

## Install

```sh
omarchy plugin add https://github.com/zmata535-dev/qnowledge.git --enable
```

If you need to place or move the bar widget manually:

```sh
omarchy bar put zm.qnowledge --section right
```

## Update

```sh
omarchy plugin update zm.qnowledge
```

## Local Development

If you are developing from a local checkout instead of `omarchy plugin add`:

```sh
ln -s ~/Work/qnowledge ~/.config/omarchy/plugins/zm.qnowledge
omarchy-shell shell rescanPlugins
omarchy plugin enable zm.qnowledge
omarchy bar put zm.qnowledge --section right
```

## IPC

```sh
omarchy-shell zm.qnowledge toggle
omarchy-shell zm.qnowledge open
omarchy-shell zm.qnowledge close
omarchy-shell zm.qnowledge toggleSide
```
