# Feature boundaries

Each approved feature has presentation, application, domain and data folders.
Only auth services/providers are implemented in Phase 1. Other folders reserve
the approved structure; no dummy repositories, production records or screens.

Presentation consumes Riverpod application providers. Data implements domain
contracts and maps SDK failures to safe AppFailure values. Firebase instances
come from core/services and are created only after bootstrap succeeds.

Before farm features are enabled: implement membership-enforced repositories,
Emulator-tested rules, session/farm route gates, logout cache/pending-write
policy and farm-scoped provider invalidation. No phase-1 repository reads or
writes business data. Do not put credentials in shared_preferences.
