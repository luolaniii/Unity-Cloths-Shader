# Unity 布料材质渲染项目

基于 Unity URP 渲染管线开发的布料材质渲染系统，实现了高质量、真实感的布料视觉效果。

## 📋 项目概述

本项目专注于实现高质量的布料材质渲染效果，通过自定义 Shader 和 HLSL 代码实现了完整的光照、阴影、反射和法线贴图系统。项目展示了从底层算法到渲染管线的完整实现，适合学习 Unity 渲染技术和 Shader 开发。

## ✨ 核心特性

### 渲染技术
- **自定义 Shader 开发**：使用 HLSL 编写完整的顶点/片段着色器
- **高级光照系统**：实现主光源、多光源支持、实时阴影计算
- **法线贴图技术**：基于 Box-Muller 变换算法生成随机法线
- **PBR 材质系统**：完整的基于物理的渲染实现
- **环境反射**：支持环境贴图反射和 LOD 控制

### 性能优化
- URP SRP Batcher 支持
- 多实例化渲染
- 动态批处理优化

## 🛠️ 技术栈

- **引擎**：Unity 2023.2.20f1
- **渲染管线**：Universal Render Pipeline (URP) 16.0.6
- **着色器语言**：HLSL
- **开发工具**：Unity Shader Graph

## 📁 项目结构

```
Assets/
├── Scripts/                    # HLSL 脚本
│   ├── GenerateNormalRandom.hlsl    # Box-Muller 变换实现随机法线生成
│   └── MainLight.hlsl               # 主光源和附加光源处理
├── Shader/                      # 着色器文件
│   ├── Skirt.shadergraph            # Shader Graph 可视化着色器
│   └── SkirtManual.shader           # 手写 HLSL 着色器
├── Materials/                   # 材质文件
├── Textures/                    # 纹理资源（PBR 贴图）
├── Models/                      # 3D 模型
└── Scenes/                      # 场景文件
```

## 🎯 核心技术实现

### 1. Box-Muller 变换算法
通过 Box-Muller 变换将均匀随机分布转换为正态分布，用于生成随机法线偏移，实现布料细节纹理效果。

```hlsl
// 核心算法实现
void GenerateNormalRandom_float(float2 seed, float min, float max, out float3 Out)
{
    float u1 = RandomFloat(seed);
    float u2 = RandomFloat(seed + float2(132.54, 465.32));
    
    // Box-Muller 变换
    float radius = sqrt(-2.0 * log(u1)) * 4.0;
    float theta = 2.0 * 3.14159265 * u2;
    
    float x = radius * cos(theta);
    float y = radius * sin(theta);
    
    Out = float3(x * (max - min) + min, y * (max - min) + min, 1);
}
```

### 2. Reoriented Normal Mapping
实现正确的法线混合，将随机法线与原始法线进行混合，保持方向的合理性。

### 3. 完整光照系统
- **主光源**：方向、颜色、距离衰减、阴影衰减
- **附加光源**：支持场景中多个光源的实时渲染
- **光照模型**：Lambert 漫反射 + Blinn-Phong 镜面反射

### 4. 环境反射
基于法线的环境贴图反射计算，支持 LOD 控制和反射强度调节。

## 🚀 快速开始

### 环境要求
- Unity 2023.2.20f1 或更高版本
- Universal Render Pipeline (URP) 16.0.6

### 使用步骤

1. **克隆或下载项目**
   ```bash
   git clone <repository-url>
   ```

2. **打开项目**
   - 使用 Unity Hub 打开项目
   - 确保 Unity 版本为 2023.2.20f1及以上

3. **导入依赖**
   - 项目会自动导入 URP 包
   - 等待 Unity 完成资源导入

4. **运行场景**
   - 打开 `Assets/Scenes/SampleScene.unity`
   - 点击 Play 按钮运行

### 材质参数说明

| 参数 | 说明 | 默认值 |
|------|------|--------|
| Albedo | 基础颜色贴图 | - |
| Albedo Tiling | 纹理平铺 | 1 |
| Albedo Multiplier | 颜色倍增 | 1 |
| Tint Color | 颜色叠加 | (1,1,1,1) |
| Smoothness | 光滑度 | 0.5 |
| Glitter Tiling | 闪光纹理平铺 | 10 |
| Random Normal Range | 随机法线范围 | 0.1 |
| Max Shine | 最大亮度 | 1 |
| Reflection Add | 反射叠加 | 0 |
| Reflection LOD | 反射细节级别 | 0 |
| Reflection Power | 反射强度 | 1 |

## 📸 效果展示

项目实现了以下视觉效果：
- 真实的布料材质渲染
- 动态光照和阴影
- 环境反射效果
- 细节纹理和法线扰动
