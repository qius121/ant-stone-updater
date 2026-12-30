local stus =
{
    {
        name = "张三",
        age = 16,
        score = 87.5,
        ['喜好'] =
        {
            ['球类'] =
            {
                "篮球",
                "羽毛球",
                "乒乓球"
            },
            ['唱歌'] = true,
            ['运动'] = true
        }
    },
    {
        name = "李四",
        age = 15,
        score = 92,
        ['喜好'] =
        {
            ['球类'] =
            {
                "足球",
                "排球",
                "网球"
            },
            ['唱歌'] = false,
            ['运动'] = true
        }
    }
}
con('Jack', 123, stus, nil, '110', false)
cout('Jack', 123, stus, nil, '110', false)
