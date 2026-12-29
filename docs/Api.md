# Generated API reference / 自动生成 API 参考

[English](api/en/index.html) | [简体中文](api/zh-CN/index.html) |
[Checked inventory](api/inventory.json) | [Search data](api/search.json).

Inventory and source spans come from the checked compiler; bilingual prose
is reviewed separately. Entries without reviewed prose are explicitly
structural-only signatures, not translated behavior guarantees. Public
API reference does not imply a live or production acceptance claim.

Regenerate the root reference through the Wang repository's existing
external API renderer, using a verified exact compiler:

```sh
python3 -B tools/GenerateApi.py --wang-root /path/to/wang --wang /path/to/wang-binary --component root
```

Use `--check` for exact deterministic comparison, no output replacement.
The generator performs checked symbol queries only, never executes application
code or implicitly installs dependencies. It removes only its own temporary
output profile. Optional child references require explicit exact application v3
lock owner / cache root / alias. Reproduce the exact same reviewed lock graph
using the Wang repository's database API graph fixture.

清单/签名由编译器检查生成；双语行为说明为独立人工审查。未审查项仅
为结构签名，非完整翻译或生产结论。使用精确编译器和已审查依赖锁。

Current root125 entries /10 reviewed, child [pool5/5](../pool/docs/api/en/index.html) ([中文](../pool/docs/api/zh-CN/index.html)); source 6d07952.
