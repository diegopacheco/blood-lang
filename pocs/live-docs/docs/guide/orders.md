# How an order moves

An order is always in one state.

```mermaid
stateDiagram-v2
    [*] --> Waiting
    Waiting --> Brewing : barista free
    Brewing --> Ready : cup full
    Ready --> [*] : picked up
    Waiting --> Cancelled : customer leaves
    Cancelled --> [*]
```

The till sends each order as JSON:

```json
{ "drink": "latte", "size": 240 }
```

Next: [who talks to whom](messages.md).
