# Who talks to whom

```mermaid
sequenceDiagram
    participant C as Customer
    participant T as Till
    participant B as Barista
    C->>T: one latte
    T->>B: latte, 240 ml
    B-->>T: ready
    T-->>C: calls the name
```

Prices are in [the menu](../menu.md#what-people-order).
