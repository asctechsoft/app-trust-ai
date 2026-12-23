# Quy trình AI hỗ trợ

| Bước | Input | Output (`output/<ngày>-<tên>/`) |
|---|---|---|
| 1 Plan | `input/01` | `coding-plan.md` |
| 2 Build Context | `input/01,02,04,05` | `development-context.md` |
| 3 Implement | context | source code |
| 4 Test | AC, BR | `test-results.md` |
| 5 Review | diff | `ai-review-summary.md` |
| 6 Quality Gate | checklist | `quality-gate.md` |

Mẫu ở `templates/`. Con người Approve trước khi commit / push / gửi build.
