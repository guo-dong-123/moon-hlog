# MoonHlog 项目验收清单

适用版本 v0.5.1，固定编译器 `moonc 0.10.14+7d59c7ec9`。按照 MoonTrace 项目的九项验收方式核查。

| 验收项 | 复核入口 |
| --- | --- |
| MoonBit 实现与编译器要求 | `.moonbit-version`、`scripts/check_toolchain.py`，本地和 CI 固定 0.10.14 |
| 公开仓库与可追溯提交 | [GitHub](https://github.com/guo-dong-123/moon-hlog) |
| 核心功能可运行 | V2 解码、聚合、窗口比较、多分片合并、稳定性分析、CLI 导出 |
| README 与接入说明 | [README](../README.md)、[接入指南](INTEGRATION.md) |
| 自动化检查、构建与测试 | [CI](https://github.com/guo-dong-123/moon-hlog/actions/workflows/ci.yml) |
| 可运行示例 | [评委演示](REVIEWER_DEMO.md)、[真实双 Runner 采集](evidence/distributed/README.md) |
| 核心边界与集成测试 | 四后端各 32 项库测试，独立接入各 3 项，Java 对照、CLI 退出码、报告一致性 |
| Mooncakes 分发 | [正式包](https://mooncakes.io/docs/guo-dong-123/moon-hlog@0.5.1)，独立消费模块及 CLI 安装 |
| 开源许可与引用 | MIT [LICENSE](../LICENSE)，README 及申报书列出格式和依赖来源 |

## 本地复现

```sh
python3 scripts/check_toolchain.py
python3 -m unittest discover -s scripts -p 'test_*.py'
moon update
moon check --target all --deny-warn
moon test --target all --deny-warn
moon test --target native --enable-coverage --deny-warn
moon coverage report -p guo-dong-123/moon-hlog -f summary
moon build --target native --release --deny-warn
scripts/verify-interop.sh _build/native/release/build/cmd/hlog/hlog.exe
scripts/generate-report-evidence.sh _build/native/release/build/cmd/hlog/hlog.exe "$(mktemp -d)"
moon package
scripts/verify-consumer.sh _build/publish/guo-dong-123-moon-hlog-0.5.1.zip
```

核心库 native 单元测试覆盖工具报告为 364/401 个覆盖点，即 90.8%。CLI 的端到端输入、报告、门禁及退出码由 Java/Python 集成脚本另行验证。[原始统计](evidence/core-coverage.txt)。

双 Runner 真实 workload 复核与大日志三次中位数测试分别见 [分布式验证](evidence/distributed/README.md) 和 [性能验证](STREAMING_BENCHMARK.md)。赛事最终验收由组委会判定。
