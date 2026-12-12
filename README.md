# 演示001 · Skybound 飞行原型

在 Roblox Studio 的「演示001」中点击 Play。场景以 Studio 云端工程为准，Place ID 为 85193588251702。本地是脚本和测试场生成工具的副本，不含原始地图与界面素材。

## 试飞

从圆台朝青色蹦床走。弹射时按住空格，按 WASD 飞行，松开空格滑翔，按住 Q 俯冲。手机用摇杆和单独的上升、俯冲按钮。导航显示相对于相机的水平方向、水平距离和高度差，距离单位为 stud。

第一段向前，第二段向右前，第三段向左前（相机方向保持出生时的朝向）。依次降落在 150、300、500 高度的平台。体力落地恢复。从空中直接落到蹦床后，先走出边缘再走回去。测试场没有自动返航，落到远处可通过 Roblox 菜单重置角色。

## 工程位置

- `Workspace.中心` 保留原地图。新增对象在 `Workspace.SkyboundCourse`，原有 `SpawnLocation` 已移到中心圆台旁。
- `ServerStorage.SkyboundArchive.StarterGui` 保存原有的 21 个界面，脚本随界面一起保留。缺少依赖和素材权限的旧界面暂时不参与运行。
- `src/shared/FlightConfig.luau` 集中设置速度、体力和弹射高度。测试数值随脚本加载。
- `src/shared/FlightHud.luau` 创建状态栏、导航及触屏按钮。
- `src/server/SkyboundLaunch.server.luau` 在服务器检查踏入蹦床的条件，自动创建 Launch 事件。
- `src/client/SkyboundFlight.client.luau` 处理输入、角色运动与体力。原型在客户端模拟体力，后续接入捕捉和奖励时需单独做服务端校验。
- `default.project.json` 只向「演示001」同步上述代码，保留未映射对象。单独构建此配置不会生成原始地图。
- `tools/BuildCourse.luau` 记录本次测试场的搭建过程，依赖原地图和归档。已搭建的场景无需重跑。

## Git 和 Rojo

Git 在本地 `main` 分支跟踪代码、配置和文档。用 `git status` 检查变更，用 `git log --oneline` 查看历史。地图和归档 UI 仍由 Roblox 版本历史保存。

Rojo 只需启动一个服务。电脑重启后，在项目目录打开新终端运行 `rojo serve`，保持该终端开启。在 Studio 打开「演示001」，通过插件栏的 Rojo 连接 `localhost:34872`。服务仅监听本机。若出现同步预览，先核对脚本差异；如涉及地图或归档 UI，请取消连接并检查项目配置。

连接后以本地 `src` 为脚本来源。Studio 内的脚本编辑不会自动写回本地。提交前检查 `git diff`，并在 Studio 里试运行。断开插件后，可在运行服务的终端按 Ctrl+C 停止服务。

## 恢复

改动前 Studio 报告的 PlaceVersion 是 7。可在 Roblox 版本历史中先打开该版本的本地副本核对。若只需取回某个 UI，可从归档中复制到 StarterGui，先补齐脚本引用的公共模块及素材许可。原出生点的位置、大小、透明度和贴花透明度保存在 SkyboundArchive 的属性中。
