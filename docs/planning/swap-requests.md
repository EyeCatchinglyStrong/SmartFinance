# Task Swap Requests (pending)

Messages Mohammad Yavari sends before any swap happens. Nothing here is applied until the person says yes. Details and hours: [`sprint3-5-assignments.md`](sprint3-5-assignments.md) §3–§4.

| Person | What changes | Status |
|---|---|---|
| Amirhossein Rastegar | Gives 5 tasks in 005 (auth backend), gets 5 front tasks in 014 | ask |
| Aria Doostkhah | 5 of her proposed 014 tasks would go to Amirhossein | ask (only if Amirhossein agrees) |
| Mahziar Mirazimi | 5 new 020 load-test devops tasks are assigned to Mohammad Yavari; Mahziar is proposed for 019 T001 and 021 T011 | confirm (hand back if he prefers) |
| Roham Izadidoost | No swap: asks him to do 018 T005 (seal the admin proto) first in Sprint 4 | ask |

## Amirhossein

> Hi Amirhossein! Quick question about 005: have you started the auth backend yet, even locally?
>
> My Sprint 4 work (sync, spaces, account deletion, admin) sits right on top of five pieces of it:
> - #263 the DEK encryptor
> - #264 the JWT issuer
> - #266 the rate limiter
> - #267 the auth middleware
> - #268 the problem types
>
> If you haven't started those, could I take them? In return you'd get five Sprint 3 front tasks from Analytics (014):
> - #589 period helpers
> - #590 Excel/CSV cell escaping
> - #591 the analytics provider
> - #593 the Excel exporter
> - #600 the network guard test
>
> It's about the same amount of work (≈ 9 h vs 8 h). You keep the rest of 005: OTP, use cases, controllers, and all the front.
>
> If you've already started any of the five, just tell me which ones and I'll leave them with you. Totally fine either way.

## Aria

> Hi Aria! In the Sprint 3–5 plan you're proposed for the front of Analytics (014) and Privacy (017). Those aren't assigned yet, so tell me if you'd prefer something else.
>
> One thing to check: if Amirhossein agrees to swap with me, five of the 014 tasks would go to him instead of you (#589, #590, #591, #593, #600). That takes about 8 h off your plate, and you're currently the heaviest on front. Is that OK with you?

## Mahziar

> Hi Mahziar! In the new tasks (020, performance), I've put myself on the load-test chain so the baseline and the optimizations don't wait on each other:
> - #729 Compose observability profile
> - #730 the perf reference environment
> - #731 seeders + k6 scenarios
> - #732 the baseline run
> - #742 the report script
>
> In return, #699 (019 inventory + SOPS skeleton) and #757 (Swagger check on staging) are yours, since your provisioning and staging work needs them. You keep all the Helm/k3s/observability work in 019.
>
> None of this was assigned to you before, but it's your area, so if you'd rather keep the k6 chain, say so and I'll hand it back.

## Roham

> Hi Roham! No swap, just a request. Could you do 018 T005 (#666) first when Sprint 4 starts? It seals the admin proto (draft in `specs/018-admin-portal/contracts/admin.proto.draft`, about 1 h).
>
> Both your template-induction and quality work and my core side build on it. Once it's sealed we can each work against the generated stubs without waiting for each other. Feel free to change anything in the draft before sealing.
