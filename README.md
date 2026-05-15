# swarm-lead

AI agent swarm coordination using GitHub as the communication backbone.

## Architecture

```
GitHub (persistent coordination layer)
├── Issues = tasks assigned to agents
├── Comments = progress updates, questions, answers
├── Labels = agent identity, status, priority
├── Projects = kanban board for all active work
└── Discussions = strategic decisions, cross-agent context

Zellij (runtime layer)
├── Tabs = one per agent
├── Lead tab = runs coordinator scripts
└── Screen dump = fallback for permission prompts

Claude Code (execution layer)
├── Each tab runs a Claude Code instance
├── Agents read their assigned issue for context
├── Post results as comments
└── Sub-agents spawned for parallel research
```

## Scripts

| Script | Purpose |
|--------|---------|
| `lead.sh` | Main polling loop — monitors tabs + GitHub issues |
| `dispatch.sh` | Create a task issue and assign to a tab/agent |
| `approve.sh` | Smart approval for permission prompts in zellij tabs |
| `status.sh` | Dashboard of all agents and their current state |

## Usage

```bash
# Start leading the swarm
./lead.sh

# Dispatch work to an agent
./dispatch.sh --tab 3 --title "Port action-parser to Swift" --criteria "compiles, tests pass"

# Check status
./status.sh
```
