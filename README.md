# 森语旅人 · Whisperwood Travelers

[在线试玩](https://whisperwood-travelers.nano-live2d-studio.workers.dev/) · [下载游戏源码](https://github.com/Return7-T/whisperwood-travelers/archive/refs/heads/main.zip)

一款用 Godot 4.8 制作的 HD-2D 回合制 RPG 试玩版。带领四人小队在森荫镇拜访镇民、进酒馆听歌，沿荧光林道挑战苍林鹿神，或从北侧山脊走进雪境，在白烛教堂寻找破冰的线索。

[![森荫镇的水车与石桥](web/public/town.webp)](https://whisperwood-travelers.nano-live2d-studio.workers.dev/)

## 本地运行

用 Godot 4.8 标准版导入 [godot_project/project.godot](godot_project/project.godot)，等待首次资源导入结束后按 F5。也可以在仓库根目录运行以下命令。

```bash
godot --headless --path godot_project --import
godot --path godot_project
```

游戏可离线运行，无需 API 密钥。进度只在本次运行期间保留。

| 按键 | 操作 |
| --- | --- |
| WASD / 方向键 | 移动 |
| E / Enter | 交互、对话 |
| Shift / R | 按住冲刺、切换跑步 |
| 1 / 2 / 5 | 森荫镇、荧光林道、林间酒馆 |
| 3 / 4 | 苍林鹿神、野怪演练 |
| I / B | 战斗中选择急救药、蜂蜜面包 |
| H / M | 操作提示、静音 |

## 网页版

安装与 Godot 版本匹配的 Web 导出模板和 Node.js 22 或更新版本。在仓库根目录运行以下命令，用浏览器打开 [本地试玩页](http://127.0.0.1:8000/)。

```bash
bash web/build.sh
python3 -m http.server 8000 --bind 127.0.0.1 --directory web/dist
```

构建脚本会导入游戏资源、导出单线程 Web 版、检查教堂模型，再生成静态网页。建议用支持 WebGL 2 的桌面浏览器。首次加载会提前准备地图和战斗场景，减少切换时的停顿。

## 代码和素材许可

- **代码**采用 [MIT 许可证](LICENSE)，包括 GDScript、着色器、场景逻辑、网页代码和构建脚本。允许修改、分发和商业使用代码，请保留版权和许可声明。
- **角色美术**中 GPT、DeepSeek 和 Claude 的像素角色、立绘及战斗插画参考了 [ZipZipPipe（胖次狐）](https://space.bilibili.com/4168597) 的角色设计及 [lmy414/ai-chan-sheets](https://github.com/lmy414/ai-chan-sheets) 的设定补全，改编为游戏造型和动画。这些改编按 [CC BY-NC-SA 4.0](https://creativecommons.org/licenses/by-nc-sa/4.0/) 分享，须署名、非商业使用并以相同方式共享。原始角色权利归各自权利人，详见[上游授权记录](https://github.com/lmy414/ai-chan-sheets/blob/main/版权与授权.md)。
- **字体**随附 [Noto Sans SC](https://github.com/google/fonts/tree/main/ofl/notosanssc) 的游戏用字子集，遵循 [SIL OFL 1.1](godot_project/assets/fonts/OFL.txt)。
- **其余美术、模型、音乐、音效及语音**随工程提供，供本地运行和学习，相关权利由各自权利人保留。商用时请替换素材或另行取得授权。

像素角色制作思路参考 [nb3-pixel-character-craft](https://github.com/cayden970207/nb3-pixel-character-craft)。
