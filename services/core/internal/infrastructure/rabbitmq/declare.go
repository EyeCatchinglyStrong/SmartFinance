package rabbitmq

import (
	"fmt"

	amqp "github.com/rabbitmq/amqp091-go"
)

// DeclareTopology declares the exchange, every queue and every binding in t on
// ch. Declaring is idempotent as long as the arguments match what the broker
// already has, so every process may call it on start-up.
func DeclareTopology(ch *amqp.Channel, t Topology) error {
	if err := ch.ExchangeDeclare(t.Exchange, "topic", true, false, false, false, nil); err != nil {
		return fmt.Errorf("declare exchange %q: %w", t.Exchange, err)
	}
	for _, q := range t.Queues {
		if _, err := ch.QueueDeclare(q.Name, q.Durable, false, false, false, amqp.Table(q.Arguments)); err != nil {
			return fmt.Errorf("declare queue %q: %w", q.Name, err)
		}
		for _, key := range q.BindingKeys {
			if err := ch.QueueBind(q.Name, key, t.Exchange, false, nil); err != nil {
				return fmt.Errorf("bind queue %q to %q: %w", q.Name, key, err)
			}
		}
	}
	return nil
}
