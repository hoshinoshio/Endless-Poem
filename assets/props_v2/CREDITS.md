# props_v2 素材来源

- 场景道具、时间锚、大钟、观测环、镜筒、灯、断桥、石砖、灯廊残像：three.js 建模渲染（源码在仓库外 `../asset_pipeline/tools/`），其中钟面、桥、灯、提灯、碎锚经本机 ComfyUI Krea-2 Turbo img2img 细化，再统一调色板像素化。
- 特效中的柔光贴图：Kenney Particle Pack，CC0 1.0（见 `KENNEY_PARTICLE_LICENSE.txt`），已缩小并重新着色。
- 重新生成：`node tools/render.mjs`（加 `HIRES=1` 出高分辨率底图）→ `tools/comfy_refine.py` → `tools/pixelize.py` → `tools/fx.py` → `tools/package.py <pipeline> <repo>`。
