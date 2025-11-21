// Generate a random float in [0, 1], based on a seed (e.g. UV coordinate)
float RandomFloat(float2 seed)
{
    // Classic hash：dot -> sin -> frac，把 seed 映射到 0~1
    return frac(sin(dot(seed, float2(12.9898, 78.233))) * 43758.5453) + 0.00001;
}

// Generate a pair of normally distributed random offsets using the Box-Muller transform.
// We feed two uniform random numbers u1,u2 into the transform, which gives us two
// Gaussian distributed values x,y (mean=0, variance=1). These are later scaled into [min,max]
// so the caller can control the strength of the perturbation.
void GenerateNormalRandom_float(float2 seed, float min, float max, out float3 Out)
{
    // 先得到两个 [0,1) 的均匀随机数
    float u1 = RandomFloat(seed);
    float u2 = RandomFloat(seed + float2(132.54, 465.32));

    // Box-Muller 公式：把均匀分布转换成正态分布
    float radius = sqrt(-2.0 * log(u1)) * 4.0;
    float theta = 2.0 * 3.14159265 * u2;

    // polar (r,theta) -> Cartesian (x,y)
    float x = radius * cos(theta);
    float y = radius * sin(theta);

    // 把标准正态分布缩放到 [min, max]
    float2 result;
    result.x = x * (max - min) + min;
    result.y = y * (max - min) + min;

    // 输出随机法线的 XY 偏移，Z 固定为 1（方便后续与原世界法线相加）
    Out = float3(result.xy, 1);
}