-- Coordinates are relative to the original plaza. Keep A-C and the first five
-- species IDs stable so the course and existing inventories remain compatible.
local v,rgb=Vector3.new,Color3.fromRGB
local E={
    Zones={
        {0,"晴空草原",rgb(100,242,181),"靠近风带或到青色训练台加入"},
        {200,"风车群岛",rgb(255,207,110),"金色气流加速上升"},
        {500,"巨木云林",rgb(77,220,177),"靠近树冠寻找隐匿宠物"},
        {1000,"雷暴云海",rgb(167,156,255),"雷雨中闪耀宠物更常见"},
        {2000,"极光天域",rgb(134,237,255),"借极光飞向天顶"},
    },
    CreatureWings={"蜜糖蜂翼","风车帆翼","花藤叶翼","霹雳鳐翼","星轨龙翼"},
    Islands={
        {"A",v(0,150,-172)},{"B",v(119,300,-301)},{"C",v(-32,500,-443)},
        {"D",v(-165,800,-620)},{"E",v(40,1150,-810)},{"F",v(232,1580,-970)},
        {"G",v(15,2080,-1200)},{"H",v(-245,2690,-1400)},
        {"I",v(30,3340,-1580)},{"J",v(280,4000,-1800)},
    },
    Tasks={"按住空格或上升起飞","靠近空中的蜜羽雀","回到广场落地交付","让宠物产出第一根羽毛",
        "打开羽翼页完成进阶","降落 A 岛领奖","交付三种宠物"},
    Days={{80,0},{120,1},{200,2},{320,3},{500,5},{800,8},{1200,15}},
    Goods={
        {"Auto","自动收集","在线礼物到时自动领取"},
        {"Reserve","候补双栏","收益最高的两只闲置宠物额外生产"},
        {"Trail","流星拖尾","飞行时展开流星光带"},
        {"Cash","双倍金币","生产栏金币产量翻倍"},
        {"Plume","双倍羽毛","每次产羽获得两根"},
        {"Skin","霞光羽翼","换上珊瑚粉与金色羽翼"},
    },
}

function E.zone(y)
    for i=#E.Zones,2,-1 do if y>=E.Zones[i][1] then return i end end
    return 1
end
function E.weather(t,y)
    local cycle=math.floor(t/120)%3
    if cycle==1 then return y>=1000 and y<2000 and "雷雨" or "顺风" end
    if cycle==2 then return "星辉" end
    return "晴朗"
end
function E.shiny(index,t,y)
    local weather=E.weather(t,y)
    local threshold=weather=="雷雨" and 5 or weather=="星辉" and 3 or 1
    return (math.floor(t/120)+index*7)%12<threshold
end
function E.wind(pos)
    if pos.Y>=2000 then return 12 end
    if pos.Y<200 or pos.Y>=500 then return 0 end
    local d=pos-E.Islands[2][2]
    return d.X*d.X+(d.Z+10)^2<34^2 and 20 or 0
end
function E.landing(pos)
    for i,item in E.Islands do
        local d=pos-item[2]
        if d.Y>0 and d.Y<8 and d.X*d.X+d.Z*d.Z<=25^2 then return i end
    end
end
function E.populate(life)
    local extra={
        -- name, yield, feather seconds, flight centre, primary colour
        {"晨露燕",8,40,v(46,75,-73),0xF49889},
        {"铃兰雀",16,32,v(-67,119,-100),0x9EE792},
        {"春风信使",32,23,v(-22,181,-201),0xFFDB7B},
        {"风铃鸥",48,20,v(-48,234,-241),0xAAF0FF},
        {"琥珀雕",84,16,v(128,311,-322),0xFFBA49},
        {"纸鸢鹤",120,14,v(24,388,-394),0xFF8564},
        {"流云雁",170,12,v(-64,478,-461),0xDCF2FF},
        {"苔羽鸮",180,12,v(-65,535,-493),0x91CE63},
        {"翠冠雀",195,11,v(-95,612,-519),0x5AF2B8},
        {"松果鹊",210,11,v(-145,702,-588),0xF7B06C},
        {"幽兰鸫",230,10,v(-149,818,-627),0xE695FF},
        {"荧光蜂鸟",250,10,v(-113,879,-685),0xC4FF51},
        {"森灵鹤",280,10,v(-45,966,-745),0x57D563},
        {"雷羽燕",300,9,v(0,1045,-770),0x9985FF},
        {"雨幕鸥",330,9,v(65,1178,-814),0x6BCEFF},
        {"闪电隼",360,9,v(100,1314,-881),0xFBF16E},
        {"紫电鸮",390,8,v(161,1452,-932),0xDB8BFF},
        {"风眼雕",420,8,v(211,1628,-1006),0x7060FA},
        {"苍雷鹏",460,8,v(112,1840,-1097),0x98EDFF},
        {"星尘燕",510,7,v(27,2030,-1178),0xCEA8FF},
        {"月弧鹤",565,7,v(-75,2316,-1264),0x9BFFF9},
        {"霜花雀",620,7,v(-226,2680,-1372),0xFBA1C8},
        {"极光鸾",700,6,v(-95,3020,-1486),0x67FFBC},
        {"日冕隼",800,6,v(103,3530,-1650),0xFF9D52},
        {"天穹凤凰",960,5,v(257,3972,-1777),0xFFE99C},
        -- Append only. Earlier inventories and the shiny rotation use these indices.
        -- A creature carries the look of its native zone all the way home.
        {"黄油吐司蜂",9,38,v(-45,84,-48),0xFFB333,"toast","优良"},
        {"蒲公英兔",18,30,v(54,127,-114),0xFFF5CE,"bunny","优良"},
        {"西瓜飞猪",29,24,v(-51,164,-169),0xFF899F,"melon","稀有"},
        {"风车柯基",54,19,v(46,252,-253),0xFA973B,"corgi","稀有"},
        {"气球河豚",94,16,v(83,342,-319),0xFFC630,"puffer"},
        {"纸船船长",139,13,v(-6,425,-407),0xFF8551,"captain"},
        {"灯笼菇灵",189,12,v(-69,568,-521),0xFF596A,"mushroom","史诗"},
        {"月纹晶蛾",219,11,v(-135,756,-624),0xA695FF,"moth"},
        {"浮岛巨龟",264,10,v(-72,925,-723),0x65DB87,"island"},
        {"蓄电水母",317,9,v(28,1110,-792),0x81E4FF,"jelly","传说"},
        {"涡轮机甲鲨",376,9,v(142,1382,-905),0x6E9EFF,"shark"},
        {"风眼雷鳐",446,8,v(156,1750,-1052),0x855AFF,"ray"},
        {"星环鲸",548,7,v(8,2197,-1233),0x6FBBFF,"whale","神话"},
        {"月蚀九尾狐",665,6,v(-149,2860,-1420),0xFFC7EC,"fox"},
        {"天轨星龙",916,5,v(206,3810,-1739),0x61FFF1,"dragon"},
    }
    for _,row in extra do
        local n=row[5]
        local color=rgb(math.floor(n/65536),math.floor(n/256)%256,n%256)
        local id=#life.Species+1
        local zone=E.zone(row[4].Y)
        table.insert(life.Species,{name=row[1],income=row[2],seconds=row[3],color=color,
            accent=color:Lerp(rgb(64,38,123),0.58),quality=row[7] or ({"优良","史诗","传说","神话","星耀"})[zone],
            creature=row[6],wingTheme=row[6] and zone,
            hidden=id==16 or id==17})
        table.insert(life.Paths,{id,row[4],6+id%7,0.55+0.09*(id%6)})
    end
end
return E
