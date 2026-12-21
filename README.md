# Qnowledge (`io.github.zmata535-dev.qnowledge`)

Standalone Omarchy shell plugin for **Qnowledge**, featuring a bar indicator (`assets/knowledge_line.svg`) and a floating panel with a scientific calculator, dictionary lookup, weather, and web search tools.

## Install

```sh
omarchy plugin add https://github.com/zmata535-dev/qnowledge.git --enable
```

If you need to place or move the bar widget manually:

```sh
omarchy bar put io.github.zmata535-dev.qnowledge --section right
```

## Update

```sh
omarchy plugin update io.github.zmata535-dev.qnowledge
```

## Local Development

If you are developing from a local checkout instead of `omarchy plugin add`:

```sh
ln -s ~/Work/qnowledge ~/.config/omarchy/plugins/io.github.zmata535-dev.qnowledge
omarchy-shell shell rescanPlugins
omarchy plugin enable io.github.zmata535-dev.qnowledge
omarchy bar put io.github.zmata535-dev.qnowledge --section right
```

## IPC

```sh
omarchy-shell io.github.zmata535-dev.qnowledge toggle
omarchy-shell io.github.zmata535-dev.qnowledge open
omarchy-shell io.github.zmata535-dev.qnowledge close
omarchy-shell io.github.zmata535-dev.qnowledge toggleSide
```
