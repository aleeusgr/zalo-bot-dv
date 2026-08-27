# Zalo Bot

A Zalo chatbot that auto-replies to messages using a local [Ollama](https://ollama.com/) LLM.

## Prerequisites

- `curl` and `jq`
- A running [Ollama](https://ollama.com/) instance with the `cogito` model
- A [Zalo Bot](https://bot-platform.zalo.me/) token

## Setup

1. Create a `secrets` file with your bot token:

```
BOT_TOKEN=<your-token>
```

2. Ensure Ollama is running locally:

```sh
ollama serve
ollama pull cogito
```

## Usage

Run the responder loop (polls for messages, generates AI replies):

```sh
./responder-loop.sh
```

Or use the scripts individually:

```sh
./get-updates.sh                          # poll for one message
./send-message.sh <chat_id> <text>        # send a message
```

## How it works

1. `get-updates.sh` long-polls the Zalo Bot API for incoming messages
2. The message text is sent to a local Ollama instance (`cogito` model)
3. The AI response is sent back to the user via `send-message.sh`

