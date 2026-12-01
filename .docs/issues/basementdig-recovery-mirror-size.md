# BasementDig recovery records amplify chunk saves

Basement Building Workshop item 3806513504, version 1.6.13, stores a complete recovery record in `aparosa_BD_record` on the anchor and each basement tile. The chunk serializer saves each square's mod data independently.

On December 1, 2026, the PostgreSQL checkpoint for server-map cell `89,248` held 230.23 MiB of native chunk payload. Its basement level accounted for 227.34 MiB. One square record was identical on 1,925 tiles. Its 110,666-byte payload included 110,653 bytes of square mod data, primarily the full layout with 2,755 expansion entries. This observed cell motivated the [companion migration](../features/map-load-compatibility-patches.md#basementdig-recovery-storage).

The migration has passed offline tests. Production save shrinkage and live restart recovery remain to be verified on a staging copy.

## Steam comment draft

> In Basement Building 1.6.13, `aparosa_BD_Mirror.writeCopies` stores the complete recovery record in the square modData of every basement tile. We found a large expansion where one 108 KiB square record appeared byte-for-byte on 1,925 tiles. The basement level contributed about 227 MiB of native chunk payload in one server-map cell. Each chunk save serializes those tables separately, and loading decodes them again. We understand why anchor-only recovery failed when an expansion chunk saved later. Our server companion is testing a separate recovery checkpoint with stable basement IDs and revisions, plus gradual migration of existing square copies.
