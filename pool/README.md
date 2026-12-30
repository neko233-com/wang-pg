# wang-pg-pool

An optional single-owner, operation-only pool for the existing PostgreSQL
local SCRAM driver. No raw Session or transport is returned. The parent
package does not import this child, so root users retain their original
compiler/dependency requirements. This child requires the compiler's
checked module-local private fields.

```wang
import Pg;
import PgPool;
// seed: fresh independently generated CSPRNG 32-byte lowercase hex string;
// nonce: fresh unpredictable SCRAM nonce from the caller.
fn usePool(seed:string,nonce:string,password:string){
    const p=PgPool.NewLocalScramPool("127.0.0.1:5432","app","db",password,seed,4,1500,30000);
    const lease=p.Acquire(nonce);
    if(lease.Ok){
        const parameters:List<Pg.BinaryParameter> = List.New();
        parameters.Push(Pg.Int32Parameter(7));
        const result=p.ExecuteBinary(lease,"SELECT $1",parameters,1,1,16384);
        if(result.Ok){Io.Println(result.Rows.Get(0).Get(0).Integer);}
        p.Release(lease);
    }
    p.Close();
}
```

## Contract

- 1–64 slots; no waiting, one connection attempt only on empty slot. Timeouts
  1–60000ms per driver operation, idle lifetime 0–600000ms (0 no reuse).
  Sweep explicitly or on Acquire, no worker/thread. Pool full/refusal known
  before query dispatch. No auto replay, reconnect or hidden health query.
- Pool identity seed must be caller-generated unique 32 random bytes,
  64 lowercase hex, independently per pool. Only its digest is kept; no
  internal CSPRNG or guarantee when caller repeats seed. SCRAM nonce fresh
  each acquisition. Credentials held in private in-memory string until
  Close; no guaranteed zeroization. Literal numeric loopback only.
- Lease immutable private identity/index/generation, external direct access,
  construction or concrete pool type downcast rejected by checker.
  Pool.IsActive tests leased generation; transport may already be closed
  after uncertain operation, so check each result and always Release.
  Pool is single-owner; no simultaneous calls/threads. No public raw Session.
- Only known synchronized idle UTF8 connection with exact successfully
  completed DISCARD ALL/Ready, empty response rows/columns, can return idle.
  Active/failed transaction, disconnected/unknown/error/reset failure,
  expiry or disabled reuse hard-close; no automatic rollback command/replay.
  An idle peer can independently disconnect; next explicit query reports
  uncertain outcome and closes, no hidden resend. Close invalidates all
  leases, hard closes owned slots. Explicit Release/Close required.
- Caller must use trusted allowlisted SQL templates and bound parameters,
  not grant arbitrary DB authority to untrusted input. This is not a
  database authorization boundary, TLS pool, multithreaded pool, production
  benchmark or generic cancellation/recovery engine.

## Exact scoped evidence

Compiler Wang1.0.10 Mac SHA256
`2dcb5f22773f6d4a134db167619eaa9b3b5f58f4fabc22b122f50b03136f3882`
(private-field/ownership capable). Run `RunLocalTests.sh` from this child
or parent: strict source and consumer, pure admission and internal
generation exhaustion VM/native each 1+1, three actual external checked
private field/direct forge/hidden concrete cast rejections. The test-only
generation snippet is appended to a disposable source copy; no mutation
test hook is exported.

Actual `RunPoolSession.sh` (cached disposable PG16.16 ARM64 Kiri,
1CPU/256MiB, private random localhost and synthetic SCRAM) strict5 modules,
208 functions,33 structs, Mac VM/native:
two slots actual distinct backend PIDs, bounded refusal, cross-pool distinct
seeds rejected, stale generation refused, idle expiry, exact reset on same
backend removing temporary table/application setting, active transaction
discarded and rolled back, unsupported infinity unknown closes and next
new lease uses different backend, explicit commit. Independent psql
one committed synthetic row each lane and zero residual sessions. Only own
temporary container/scratch removed. No external/user DB.

Acquire exact public root + pool same-source snapshot in one v3 lock, no
implicit floating runtime; exact cold receipt follows publication.

Current exact public root+pool snapshot
`6d079526be2438a5bb7c72bd40f890bd50db1381` fresh two-row v3 lock
`4274f7cc79761f857a4ae9992d02f7ef8ad205e308f8a64353efaf4f5707e4a4`,
Git disabled after acquisition: ordinary strict5/206/33, nested installed
list1 and VM/native1/1, lock unchanged. Run
`WANG_GATE_COMPILER=wang bash pool/RunColdPool.sh <exact pin>` from parent.
This is separate from the actual disposable database fixture.

Current verified desktop Wang provides Crypto.SecureRandomBytes. Explicitly generate independent32-byte identity and24-byte fresh nonce Results, check success before Crypto.HexEncode. Entropy failure aborts admission; no hidden RNG, fallback or retry.

Shared trusted adapter seam: `NewTrustedPoolEngine` returns a
`TrustedPoolEngine` with `AcquireWithConnector(nonce,connector)`. Connector
is borrowed only synchronously, not stored; its trusted implementation must
return a fresh, authenticated, unaliased Session and keep the same endpoint,
credentials and trust policy for the engine lifetime. This is an explicit
trusted application integration boundary, not a DB security sandbox. Local
and optional [verified TLS](../pool-tls/README.md) wrappers keep private
configuration and expose only `Pool`; neither casts to TrustedPoolEngine.
Exact existing local live regression VM/native passes after extraction,
synthetic admission now 2/2 plus generation1/1 each, no-hidden retry tested.

Canonical source migration checked under CWANG=0 strict19f primary local root/child graph; historical live DB/native receipts are version-bound, not current peer qualification.

Exact canonical installed public source96b3be1fa13fda1749f8262560411a26917636fb four-row v3 lock d51a9efc0cd13bfdf987b6cd2e3f56291592a5eda73a14c97b2ec396a57b1775 (unchanged), strict 8 modules/255 functions/41 structs ownership clean with Git-only PATH and CWANG=0 retirement compiler19f2689. Pool API regenerated from locked alias. No actual database contact.
