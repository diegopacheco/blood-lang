# Coffee Shop

How the shop takes an order, from the counter to the cup.

## Pages

- [How an order moves](guide/orders.md)
- [Who talks to whom](guide/messages.md)
- [Menu and prices](menu.md)

## The short version

```mermaid
flowchart LR
    A[Customer] --> B[Counter]
    B --> C{Paid?}
    C -->|yes| D[Barista]
    C -->|no| A
    D --> E[Cup]
```

> Save any file in this folder and this page reloads.
