# 代码库结论（conclusion）

## 范围与说明
- 覆盖仓库内源码、配置、脚本、数据库 schema 与迁移文件。
- 未纳入 `node_modules/`、`package-lock.json`、`scripts/__pycache__/` 等第三方或自动生成内容（如需覆盖请说明）。
- 总结按模块粒度组织；代码标识符与注释保持原样。

## 总体业务链路（跨模块）
- 动态库配置（`Library`）与模板（`Template`）→ 生成主图 prompt（`Record` + `Prompt`）→ 生成差异 prompt → 组合/批量策略 → BullMQ 入队 → Provider 生成主图/差异图 → Python stitch 多语言合成 → `ImageVariant` + 文件系统落盘 → 监控/同步/错误统计。

---

## 模块：路由与页面（`src/app`）
- `layout.tsx`：全局布局，注入 `QueryProvider` 与 `Toaster`，设置 `lang="zh-CN"`。
- `globals.css`：Tailwind 基础样式与 CSS 变量、焦点与动画配置。
- `icon.tsx`：Next 元数据图标生成。
- `(dashboard)/layout.tsx`：侧边栏 + 顶部栏布局，包含 `ErrorBoundary`。
- `(dashboard)/page.tsx`：仪表盘统计卡片与快捷入口。
- `(dashboard)/libraries/page.tsx`：库管理（侧栏、表格、创建/导入/导出/配置/编辑等对话框）。
- `(dashboard)/templates/page.tsx`：模板管理与 Monaco 编辑、变量提示、校验/渲染。
- `(dashboard)/prompts/page.tsx`：主图/差异 prompt 生成 UI（含 diff 说明）。
- `(dashboard)/combinations/page.tsx`：组合管理（列表 + 详情 + 批量选择/生成）。
- `(dashboard)/status/page.tsx`：系统状态与监控卡片。
- `(dashboard)/settings/page.tsx`：设置占位页。

**页面主要消费的数据结构**（来自 API/React Query）：
- `Library`/`LibraryConfig`、`Template`、`Combination`、`Record`、`ImageVariant`、`ImageBatch`、`SystemHealth`、`ErrorLog` 等。

---

## 模块：API（`src/app/api`）
### 监控与系统
- `health/route.ts`：`HealthChecker` 汇总系统健康状态，状态码 200/207/503。
- `providers/stats/route.ts`：统计 `providerAttempts` 成功率/耗时。
- `queue/stats/route.ts`：队列 waiting/active/completed/failed 统计。

### 错误管理
- `errors/route.ts`、`errors/stats/route.ts`：`ErrorLogger` 查询/统计/清理。
- 数据结构：`ErrorLogFilter`、`ErrorStats`、`ErrorLogEntry`。

### 库管理
- `libraries/route.ts`：新建库（模板库或自定义库），分配 `order`。
- `libraries/config/route.ts`：返回库配置（snake_case 字段如 `display_name`）。
- `libraries/templates/route.ts`：返回 `LIBRARY_TEMPLATES`。
- `libraries/reorder/route.ts`：交换 `order`（事务 + 临时值）。
- `libraries/[name]/route.ts`：库级 CRUD + entries 重排。
- `libraries/[name]/[id]/route.ts`：单条 entry CRUD。
- `libraries/[name]/stats/route.ts`：库条目统计与 schema。
- `libraries/[name]/template/route.ts`：基于 schema 生成条目模板。
- `libraries/[name]/import/route.ts`、`export/route.ts`、`bulk-delete/route.ts`：导入/导出/批量删除。

### 模板管理
- `templates/route.ts`、`templates/[id]/route.ts`：模板 CRUD。
- `templates/[id]/libraries/route.ts`：模板引用库统计。
- `templates/validate/route.ts`：模板语法校验。
- `templates/render/route.ts`：渲染模板（仍有固定库名读取逻辑）。
- `templates/variables/route.ts`：变量列表（含 DIFF 变量）。

### Prompt 生成
- `prompts/variables/route.ts`：基于库与 schema 提供变量元数据。
- `prompts/generate/main/route.ts`：主图 prompt（仍检查固定 required libs）。
- `prompts/generate/diff/route.ts`：差异 prompt。
- `prompts/export/route.ts`：JSON/TXT/ZIP 导出。

### 组合管理
- `combinations/route.ts`：组合列表/创建。
- `combinations/preview/route.ts`：策略组合数预览。
- `combinations/strategy/route.ts`：v2 策略生成（多选 + 空数组=全选）。
- `combinations/batch/route.ts`：批量删除组合 + 文件。
- `combinations/[id]/route.ts`：组合详情/删除。
- `combinations/[id]/generate/route.ts`：单组合生成 variant。
- `combinations/[id]/variants/[variantId]/language/route.ts`：补齐语言图片。

### 图片与批量
- `images/generate/single/route.ts`：单图生成（`ImageGenerator`）。
- `images/generate/batch/route.ts`：批量生成（`BatchGenerator`）。
- `images/generate/batch/[batchId]/route.ts`：批次状态/取消。
- `images/batches/route.ts`：批次列表。
- `images/progress/[imageId]/route.ts`：SSE 进度推送。
- `images/stats/route.ts`：图片统计。
- `images/stitch/route.ts`：手动 stitch。

### 同步修复
- `sync/check/route.ts`、`sync/repair/route.ts`、`sync/history/route.ts`：`SyncManager` 执行检查/修复/历史。

**API 请求/响应结构（Zod）**：
- `GenerateMainPromptRequestSchema`：`libraryIds`（`Record<string,string>`）+ 可选 `templateId`。
- `GenerateDiffPromptRequestSchema`：`imageId` + 可选 `libraryIds`/`customChanges`。
- `GenerateImageRequestSchema`：`imageId`、`version`、`provider`、`languageId`。
- `GenerateBatchImagesRequestSchema`：`imageIds`、`provider`、`languageId`、`libraryFilter`。
- `StrategyGenerationRequestSchemaV2`：`mainTemplateId`、`diffTemplateId`、`strategyConfig: Record<string, string[]>`。

---

## 模块：前端组件与 Hooks（`src/components` / `src/hooks` / `src/providers`）
### Shared 组件（`src/components/shared`）
- `sidebar.tsx` / `header.tsx`：导航与页面顶部结构。
- `error-boundary.tsx` / `error-state.tsx` / `empty-state.tsx`：错误与空态显示。
- `loading-spinner.tsx` / `loading-skeletons.tsx`：加载态。
- `stat-card.tsx`：统计卡片。

### Library 组件（`src/components/library`）
- `library-sidebar.tsx` / `library-table.tsx`：库列表与表格视图。
- `create-library-dialog.tsx` / `library-config-dialog.tsx` / `entry-form-dialog.tsx` / `entry-detail-dialog.tsx`：库与条目 CRUD。
- `json-entry-editor.tsx` / `schema-editor.tsx`：JSON 编辑与 schema 验证 UI。

### Combinations 组件（`src/components/combinations`）
- `combination-list.tsx` / `combination-detail.tsx`：组合列表与详情。
- `strategy-generation-dialog.tsx`：策略生成表单（多选/全选）。
- `variant-card.tsx` / `batch-progress-bar.tsx` / `batch-generation-step.tsx`：variant 与批量进度。

### Monitoring / Errors / Sync 组件
- `health-status-card.tsx` / `provider-status.tsx` / `queue-status.tsx`：健康与队列状态 UI。
- `error-filter.tsx` / `error-log-viewer.tsx` / `error-stats.tsx`：错误筛选、日志、统计。
- `sync-dashboard.tsx` / `sync-check-list.tsx`：同步检查与修复 UI。

### UI primitives（`src/components/ui`）
- shadcn/ui + Radix 包装：`Button`, `Dialog`, `Select`, `Tabs`, `Toast`, `Form` 等，统一 `cn` + `cva` 变体管理。
- 组件均为 `React.forwardRef`，保持可组合性。

### Hooks（`src/hooks`）
- `use-libraries` / `use-templates` / `use-prompts` / `use-combinations` / `use-images` / `use-dashboard`：封装 React Query 请求与状态。
- `use-batch-progress`：批量任务进度追踪。
- `use-debounce` / `use-toast`：通用工具 Hook。

### Providers
- `src/providers/query-provider.tsx`：`QueryClientProvider` + Devtools。

---

## 模块：业务逻辑（`src/lib`）
### 动态库服务（`src/lib/services`）
- `library-service.ts`：DB 驱动库配置 + TTL 缓存。
- 数据结构：`LibraryConfig`、`LibraryMetadata`、`ValidationResult`。

### 兼容层（`src/lib/config/library-config.ts`）
- 异步为主，保留同步 API（`initLibraryConfigCache`）与 deprecated 常量。
- 数据结构：旧版 `LibraryConfig`（`name`/`displayName`/`displayField`/`type`/`category`/`order`/`structureType`）。

### 模板引擎（`src/lib/engines`）
- `TemplateEngine`：支持 `{{path | filter}}`、`join`/`uppercase`/`lowercase`/`first`/`default`。
- 数据结构：`TemplateContext`、`DiffTemplateContext`、`TemplateValidationResult`、`PromptGenerationResult`、`DiffPromptGenerationResult`。
- 注意：`TemplateEngine.getAvailableVariables` 仍硬编码 `character/pose/scene/theme/style`。

### Prompt/图像生成（`src/lib/generators`）
- `main-prompt-generator.ts`：动态加载库、渲染主图模板、生成 `imageId` 并写 `Record` + `Prompt`。
- `diff-prompt-generator.ts`：基于已有记录生成差异 prompt（颜色变化 + 装饰）。
- `image-generator.ts`：三轮生成（Round1 主图、Round2 Diff、Round3 多语言 stitch）。
- `batch-generator.ts`：批量生成前置 prompt 准备 + 入队。
- `combo-manager.ts`：组合枚举（含 v2 动态策略与多选）。
- 数据结构：`ImageGenerationOptions`、`ImageGenerationResult`、`BatchGenerationResult`、`LibraryFilter`、`Combination`。

### Provider 层（`src/lib/providers`）
- `IImageProvider` 统一接口。
- `GeminiProvider`：REST `generateContent`，支持 `inlineData`/`inline_data`。
- `BytedanceProvider`：Ark API，Round2 使用 Round1 URL。
- `ProviderManager`：fallback 链路 + 统计。
- 数据结构：`ProviderConfig`、`ProviderAttempt`、`GenerationResult`、`ProviderHealthStatus`、`ProviderError`、`AllProvidersFailedError`。

### 队列与异步（`src/lib/queue`）
- BullMQ 队列与 Worker，Redis 连接与配置。
- 数据结构：`ImageGenerationJobData`、`ImageGenerationJobResult`、`ImageGenerationJobFailure`、`QueueConfig`。

### Stitcher（`src/lib/stitcher`）
- `PythonStitcher`：调用 `scripts/stitch-cli.py`。
- `TextOverlay`：`sharp` + SVG 添加文本。
- `languages.ts`：7 语言模板、字体与字号配置。
- 数据结构：`LanguageTemplate`、`StitchConfig`、`StitchResult`、`LanguageConfig`。

### Sync（`src/lib/sync`）
- `SyncManager` 统筹检查器：`LibraryConfigChecker` / `InvalidRefsChecker` / `PromptSyncChecker` / `ImageSyncChecker` / `ComboStatusChecker` / `FieldIntegrityChecker` / `OrphanChecker` / `DuplicateChecker`。
- 数据结构：`SyncIssue`、`CheckResult`、`RepairResult`、`SyncCheckSummary`、`RepairHistoryEntry`。

### 错误与监控
- `error-classifier.ts`：错误分类（Zod/Prisma/Provider/FS/Queue 等）。
- `error-logger.ts`：DB 记录、统计、清理。
- `monitoring/health-checker.ts`：Provider/DB/Queue/FS 统一健康检查。
- 数据结构：`ErrorLevel`、`ErrorCategory`、`ErrorStats`、`SystemHealth`、`ComponentHealth`。

### 导入导出与工具
- `importers/library-importer.ts`：库数据导入/导出（object/array/nested_array）。
- `export/json-exporter.ts`、`export/zip-builder.ts`：JSON/ZIP 导出。
- `utils/`：
  - `image-id.ts`：`generateImageId`/`parseImageId`。
  - `file-manager.ts`：组合文件路径、`VariantPaths`、`CombinationStorageStats`。
  - `random.ts`：配色与装饰抽样。
  - `format.ts`：时间/数字/百分比/ID 格式化。
  - `template-parser.ts`：解析 `{{library.field}}` 依赖。
  - `schema-template-generator.ts`：由 JSON Schema 生成模板样例。
  - `monaco-schema-provider.ts`：Monaco JSON Schema 配置。

---

## 模块：Schema 与验证（`src/schemas`, `src/lib/schema`）
- Zod：`RecordSchema`、`PromptSchema`、`TemplateSchema`、`CombinationSchema`、`Api` 请求结构。
- `SchemaManager`：`validateEntryAgainstSchema`、`generateFormFieldsFromSchema`、`FormField`、`ValidationResult`。

---

## 模块：数据库与迁移（`prisma/`, `atlas/`）
### Prisma 模型（`prisma/schema.prisma`）
- `Library`：`name`/`displayName`/`entries`/`schema`/`category`/`order`/`abbreviation`/`isRequired`/`metadata` 等。
- `Record`：`imageId`/`combinationId`/`variantNumber`/`libraryIds`/`outfitMinorState`/`usedDecorations`/`providerAttempts`。
- `Prompt`：`recordId`/`type`/`promptCn`/`promptEn`。
- `ImageVariant`：`recordId`/`version`/`imageMainPath`/`imageDiffPath`/`finalImages`。
- `Template`：`name`/`type`/`category`/`content`。
- `Combination`：`combinationKey`/`libraryIds`/`mainTemplateId`/`diffTemplateId`/`strategyConfig`。
- `ImageBatch`：`imageIds`/`totalImages`/`completed`/`failed`/`status`。
- `ErrorLog`：`level`/`message`/`stack`/`context`。
- 枚举：`PromptType`、`TemplateType`、`TemplateCategory`、`LibraryCategory`、`BatchStatus`。

### 迁移
- `prisma/migrations/*`：初始化 + Library 扩展 + Combination + order unique + schema sync。
- `atlas/migrations/*`：基线 + dynamic fields 扩展。
- `atlas.hcl`：以 Prisma schema 为源，定义 local/prod/ci 环境与 lint 规则。

---

## 模块：库模板（`src/lib/templates/library-templates.ts`）
- `LibraryTemplate`：`name`/`displayName`/`description`/`displayField`/`schema`/`exampleEntry`/`structureType`。
- 6 个模板：`character` / `pose` / `scene` / `theme` / `style` / `decorative_props`。
- 关键字段（保持原名）：
  - `character`：`appearance_core`, `outfit_major`, `outfit_minor`, `must_keep`, `negative_rules`, `style_anchor`。
  - `pose`：`pose_name`, `body_orientation`, `head_orientation`, `arm_position`, `leg_position`, `emotion`。
  - `scene`：`scene`, `must_objects`, `optional_objects`, `camera_preset`, `occlusion_guard`。
  - `theme`：`palette_core`, `mood_words`, `micro_props`, `decorative_props`。
  - `style`：`style_id`, `era_style`, `render_technique`, `line_weight`, `shade_level`。
  - `decorative_props`：`common_props`（嵌套数组结构）。

---

## 模块：脚本与工具（`scripts/`, `temptools/`）
- `db-snapshot.ts`：导出 DB 快照到 `context/db-snapshot/` 并生成 `_summary.md`。
- `migrate-libraries.ts` / `migrate-library-dynamic-fields.ts` / `renumber-libraries.ts`：库迁移与 order 处理。
- `start-worker.ts`：启动 BullMQ worker。
- `stitch-cli.py` / `stitch_generator.py`：Python stitch 主逻辑与 CLI。
- `test-template-engine.ts` / `integration-test.ts` / `verify-data.ts` / `view-templates.ts`：测试与诊断脚本。
- `temptools/setup-security.sh`：pre-commit/detect-secrets 三层防火墙脚本。

---

## 模块：测试（`tests/`）
- `tests/unit/providers/*`：`GeminiProvider` 与 `BytedanceProvider` 构造/配置单测（真实 API 测试 `it.skip`）。
- `tests/setup.ts`：`@testing-library` 清理与 matcher 扩展。

---

## 模块：配置与工具链
- `next.config.ts`：`images.remotePatterns`、`serverActions.bodySizeLimit`。
- `tailwind.config.ts` / `postcss.config.mjs`：Tailwind + 动画插件。
- `eslint.config.mjs`：Next + TypeScript + Prettier。
- `vitest.config.ts` / `playwright.config.ts`：单测与 E2E 配置。
- `tsconfig.json`：严格模式 + 路径别名 `@/*`。
- `justfile`：开发/测试/DB/迁移/质量检查一站式命令。
- `docker-compose.yml`：PostgreSQL + Redis。
- `components.json`：shadcn/ui 配置。

---

## 静态资源
- `public/favicon.svg`：简单 SVG favicon。

---

## 备注
- 代码中仍存在部分固定库名逻辑（例如模板变量枚举与某些生成路径），其余大部分已迁移为动态库配置。
- 如需覆盖第三方依赖源码（`node_modules/`）或自动生成文件，请告知范围。
