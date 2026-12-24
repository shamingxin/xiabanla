import Foundation

/// Each item appears once per round. At a round boundary keep the previous item out of first place.
final class CopyDeck<Item> {
    let items: [Item]
    private var remaining: [Int] = []
    private var previous: Int?

    init(_ items: [Item]) {
        precondition(!items.isEmpty)
        self.items = items
    }

    func draw() -> Item {
        if remaining.isEmpty {
            remaining = Array(items.indices).shuffled()
            if remaining.count > 1, remaining.last == previous {
                remaining.swapAt(0, remaining.count - 1)
            }
        }
        let index = remaining.removeLast()
        previous = index
        return items[index]
    }
}

struct HappinessCardCopy {
    let title: String
    let comment: String
}

enum PlayfulCopy {
    static let sunset = ["已有部分人类结束了今天的工作", "朋友们开始讨论晚饭了", "外卖骑手都替我下班了", "夕阳先打卡走了"]
    static let lava = ["检测到附近的人类正在减少", "当前工位已开启夜间生存模式", "这公司没你得散", "全楼就你这盏灯最有事业心"]
    static let hiddenLevel = "正在加载隐藏关卡…"
    static let stillHere = "检测到您仍在工位。"
    static let falseFinish = "恭喜你，下班啦！"

    static func cards(for score: Int) -> CopyDeck<HappinessCardCopy> {
        switch score {
        case 100...: return free
        case 80...99: return almost
        case 60...79: return extended
        case 40...59: return overtime
        default: return longWeek
        }
    }

    private static let free = CopyDeck<HappinessCardCopy>([
        .init(title: "下班自由人", comment: "到点就走的人真的存在。监控请把镜头转向这位选手。"),
        .init(title: "准点派掌门", comment: "一到点，鼠标和你的手自动解除蓝牙配对。"),
        .init(title: "门禁最佳拍档", comment: "读卡器那声滴，是它给你的满分。"),
        .init(title: "电梯首发", comment: "电梯门刚开，里面的人就知道主力回来了。"),
        .init(title: "人间报时器", comment: "同事看你收包，把表对了一下。"),
        .init(title: "晚饭直达", comment: "米饭还冒着热气，你赶上了它的首映。"),
        .init(title: "夕阳合伙人", comment: "晚霞这次约得很顺利，双方均准点赴会。"),
        .init(title: "工位短租客", comment: "座位到期，租客起身，交接过程没有一句废话。"),
        .init(title: "零帧起手", comment: "关机前摇这么短，建议上传操作回放。"),
        .init(title: "卡点艺术家", comment: "在规定时间交出工位，也算一种行为艺术。"),
        .init(title: "键盘放暑假", comment: "键帽集体松了口气。明天再拼音吧。"),
        .init(title: "晚风有约", comment: "今天的晚风不用给你发「我到了」。"),
        .init(title: "包先站好", comment: "拉链刚响，椅背就懂了。"),
        .init(title: "守门员", comment: "下班线守得漂亮。补时申请被你没收。"),
        .init(title: "灯还亮着", comment: "让灯单独待会儿，它也需要独立生活。"),
        .init(title: "时间物归原主", comment: "刚签收了一个傍晚，快递员说不用拍照。"),
        .init(title: "饭桌首席", comment: "这顿饭可以认真考虑加什么菜了。"),
        .init(title: "远离续集", comment: "片尾一响就退场，你对彩蛋的抵抗力很强。"),
        .init(title: "自由散步奖", comment: "如果懒得想去哪儿，沿着树荫走也算行程。"),
        .init(title: "回家种子选手", comment: "这一组动作，鞋带系着都能进决赛。"),
        .init(title: "标准答案", comment: "问：到点之后该干什么？你提交了实操视频。"),
        .init(title: "门口有人懂", comment: "不用解释。门把手已经把手递过来了。"),
        .init(title: "公园候补", comment: "工位的替补席在公园，坐哪张长椅由你挑。"),
        .init(title: "时间管理猫", comment: "到点从椅子上消失。猫看完觉得可以学。"),
        .init(title: "下线通知", comment: "工作想续聊，你的头像已经灰了。"),
        .init(title: "有边界感", comment: "电脑盖子和底座终于有空面对面聊聊。"),
        .init(title: "今日份失踪", comment: "寻人启事还没写完，当事人已经在买葱了。"),
        .init(title: "晚间档观众", comment: "自己的生活开播了，你刚好赶上片头。"),
        .init(title: "清场高手", comment: "工位只剩杯垫。好一招金蝉脱壳。"),
        .init(title: "准点派送", comment: "订单内容：把本人平安送回生活里。"),
        .init(title: "幸福满格", comment: "认真收工也是件值得高兴的小事。"),
        .init(title: "晚饭队友", comment: "你给晚饭发了组队邀请。对方秒进。")
    ])

    private static let almost = CopyDeck<HappinessCardCopy>([
        .init(title: "小幅延时", comment: "下班键略有延迟。售后说拍一下工位试试。"),
        .init(title: "电梯等等我", comment: "电梯刚准备叹气，你把手伸进来了。"),
        .init(title: "片尾彩蛋", comment: "正片结束后多坐了一会儿。导演说彩蛋就这？"),
        .init(title: "差点满分", comment: "少的那几分先记账，结账时看看能不能抹零。"),
        .init(title: "路灯候补", comment: "晚霞的班还没完全交，路灯先来认认人。"),
        .init(title: "拉链预热中", comment: "包都准备好了，就等主人通过最后一道验证码。"),
        .init(title: "小碗加班", comment: "师傅手抖，多舀了一勺。下次喊他刮平。"),
        .init(title: "下班微甜", comment: "糖放少了一点，还是能喝出今天的好。"),
        .init(title: "余数本人", comment: "整除下班时间失败，多出来的部分拿去散步吧。"),
        .init(title: "半个安可", comment: "掌声都停了，你又给键盘补了两个音。"),
        .init(title: "短暂留级", comment: "工位想让你留堂。理由栏目前还是空的。"),
        .init(title: "包装待拆", comment: "晚上的自由已经送达，放门口了记得拿。"),
        .init(title: "边线球", comment: "差点滚出下班线。边裁把旗举到一半。"),
        .init(title: "还算有盼头", comment: "日子没拿满分也行，晚餐照样可以点大份。"),
        .init(title: "微型续杯", comment: "这杯工作的杯底怎么还有一口。"),
        .init(title: "走神有理", comment: "再多坐一会儿，灵魂就要单独计返程费了。"),
        .init(title: "擦边过站", comment: "下班站到了。司机看着后视镜又等了你一秒。"),
        .init(title: "工位试用期", comment: "续坐体验结束，记得取消自动续订。"),
        .init(title: "半拍选手", comment: "大家一起收电脑，你那声啪是个切分音。"),
        .init(title: "软着陆", comment: "关掉最后一个窗口，就算平稳落地了。"),
        .init(title: "晚点广播", comment: "开往沙发方向的列车稍有延误，乘客不用补票。"),
        .init(title: "尾灯可见", comment: "自由的车刚出库，你还追得上。"),
        .init(title: "好球重播", comment: "有几球擦网，但这周的手感还行。"),
        .init(title: "纸袋保温", comment: "晚饭说它穿了外套，等你来拆。"),
        .init(title: "门口折返", comment: "走之前又回了条消息。门：合着我白开了。"),
        .init(title: "零钱时间", comment: "这点时间像兜里的硬币，攒着也能买支冰棍。"),
        .init(title: "小尾巴", comment: "下班时间长出一截尾巴，先别喂它。"),
        .init(title: "片场收音", comment: "鼠标最后那一响，收音老师说可以收工了。"),
        .init(title: "稍后就走", comment: "这四个字偶尔也可以按字面意思执行。"),
        .init(title: "橘子汽水", comment: "日子还冒着泡，找个舒服的地方慢慢喝。"),
        .init(title: "轻量级返场", comment: "安可可以有，下次咱就别加演全本了。"),
        .init(title: "晚风插班生", comment: "风来了半节课，你现在入座也能听懂。")
    ])

    private static let extended = CopyDeck<HappinessCardCopy>([
        .init(title: "工位续杯客", comment: "我点的是正常下班。谁给我升的中杯？"),
        .init(title: "晚饭缓冲中", comment: "饭可以加热，排队买它时的馋劲儿比较难。"),
        .init(title: "时间拼单", comment: "同事问还差谁成团。你看了看没关的电脑。"),
        .init(title: "电梯替身", comment: "电梯上上下下，替你完成了今日运动指标。"),
        .init(title: "背包旁听生", comment: "包听完了整段加班，回家让它写纪要。"),
        .init(title: "椅子熟人", comment: "椅子说和你只是普通朋友。它说这话的时候有点热。"),
        .init(title: "晚霞发来定位", comment: "打开时已过期。谢谢，确实很有帮助。"),
        .init(title: "进度条分身", comment: "任务进度和下班进度并排跑，裁判只看前者。"),
        .init(title: "茶凉研究员", comment: "茶在桌上成功复现室温。实验可以收了。"),
        .init(title: "番外出勤", comment: "正片看懂了，番外怎么还得本人出演？"),
        .init(title: "拉扯型选手", comment: "工位抓住了衣角。建议下次穿光滑一点。"),
        .init(title: "片尾旁白", comment: "本来应该黑屏了，旁白老师还在说「与此同时」。"),
        .init(title: "过站提醒", comment: "下一站生活。刚才那站也是生活，咱坐过了。"),
        .init(title: "临场加戏", comment: "剧本最后写着收工，有人拿铅笔补了个逗号。"),
        .init(title: "晚风转文字", comment: "晚风发了段语音。转成文字就一个字：走。"),
        .init(title: "时间贴膜", comment: "计划上贴着一层额外工时。老板，这个能撕吗？"),
        .init(title: "收工未遂", comment: "关了一个窗口，又弹出一个。打地鼠至少还有锤子。"),
        .init(title: "场边热身", comment: "钱包在等晚饭，鞋在等出门，首发还在回邮件。"),
        .init(title: "进退两难", comment: "人想走，光标想闪。建议让光标独立值班。"),
        .init(title: "低电量英雄", comment: "电量图标红了就会提醒，人也可以自己开口。"),
        .init(title: "临时加座", comment: "下班后的时间被加了把折叠椅。谁批准的？"),
        .init(title: "被窝未接", comment: "被窝打来的电话，已经给你转接到枕头。"),
        .init(title: "地球正常转", comment: "离开屏幕三分钟，地球大概率还有售后。"),
        .init(title: "半熟夜色", comment: "下班时天色几成熟，难道也要填进周报？"),
        .init(title: "笔记本邻居", comment: "你盯着屏幕，屏幕映着你。好安静的邻里关系。"),
        .init(title: "自由在路上", comment: "不用把晚上安排得多好。买颗喜欢吃的水果就行。"),
        .init(title: "散会慢动作", comment: "别人的散场是常速，你的版本开了慢镜头。"),
        .init(title: "日历投诉信", comment: "日历表示：一个格子真的只能装一天。"),
        .init(title: "加时体验卡", comment: "体验已有心得，下次可以跳过新手教程。"),
        .init(title: "晚饭观察员", comment: "菜单看了三遍，筷子表示它也想参与项目。"),
        .init(title: "工位编外灯", comment: "灯还在亮，不代表你必须陪它完成光合作用。"),
        .init(title: "时间失物处", comment: "有一小段晚上落在桌边。回头路过，记得认领。")
    ])

    private static let overtime = CopyDeck<HappinessCardCopy>([
        .init(title: "虽迟但迟", comment: "“走了吗？”“走了。”“问你呢。”“我说的是同事。”"),
        .init(title: "工位固定资产", comment: "椅子问人事，跟你绑定这么久了，年假能不能一起休。"),
        .init(title: "晚霞代收员", comment: "晚霞我替你看了。一般。……照片给你留了。"),
        .init(title: "场外热评", comment: "先别分析这分了，楼下卖炒饭的还在吗？"),
        .init(title: "人椅双排", comment: "椅子先提的解绑，说想单排几天。"),
        .init(title: "有点人脉", comment: "我认识下班按钮。要不我帮你问问。"),
        .init(title: "晚霞已读", comment: "晚霞说它来过。前台说没预约。"),
        .init(title: "补时争议", comment: "哥们，裁判的表是不是落在充电座上了？"),
        .init(title: "片尾钉子户", comment: "对制作人员名单这么感兴趣，下集给你排第一行。"),
        .init(title: "门禁认亲", comment: "读卡器沉默片刻，说你看起来有点眼熟。"),
        .init(title: "工位考古", comment: "再坐一会儿，后人就要按原址保护了。"),
        .init(title: "灯下常驻", comment: "灯：我亮是因为接了电。你呢？"),
        .init(title: "落日二手商", comment: "一手晚霞没赶上，群里还有几张原图。"),
        .init(title: "加班显眼包", comment: "茶水间最后那盏灯灭了。恭喜你赢得捉迷藏。"),
        .init(title: "工牌代言人", comment: "工牌想请个替身。它说脖子倒不累，心累。"),
        .init(title: "饭点平行线", comment: "数学老师问平行线在哪儿。你指了指饭点和空闲时间。"),
        .init(title: "路灯管理员", comment: "路灯开没开你知道，太阳怎么下的山得问别人。"),
        .init(title: "座椅升温中", comment: "建议把椅面温度加进日报。总得有个成果吧。"),
        .init(title: "工位续租", comment: "房东都没这把椅子会留人。"),
        .init(title: "走廊回声", comment: "“还有人吗？”“有吗？”第二声是走廊，不算同事。"),
        .init(title: "下班信号弱", comment: "往门口走两步试试。对，就是那个方向。"),
        .init(title: "夜色签收人", comment: "太阳下单、月亮派送，到你手里只剩夜景。"),
        .init(title: "关机辩手", comment: "支持关机的一方已完成陈词。反方是个还在转的圈。"),
        .init(title: "椅背知己", comment: "别嘴硬了，今天支撑你的确实是它。"),
        .init(title: "云端观众", comment: "今晚的天空怎么样？相册里的朋友已替你解说。"),
        .init(title: "门口编剧", comment: "这一集从拿包演到放包，人物动机相当复杂。"),
        .init(title: "收工待审核", comment: "申请理由写「天黑了」。附件请看窗外。"),
        .init(title: "夜宵入围", comment: "晚饭评选进行到现在，夜宵也获得了参赛资格。"),
        .init(title: "风在楼下", comment: "风问还要等多久。我叫它别催，给你留个路口。"),
        .init(title: "已读未走", comment: "下班时间发了消息，你回的是一个正在输入。"),
        .init(title: "时间还款日", comment: "公司欠的晚霞先记着。下一顿好吃的先给自己。"),
        .init(title: "今天就到这", comment: "剩下那点力气留给回家的路。慢慢走也算收工。")
    ])

    private static let longWeek = CopyDeck<HappinessCardCopy>([
        .init(title: "紧急撤凳", comment: "要不先把椅子撤了？双方冷静一下。"),
        .init(title: "夜班隐藏款", comment: "抽卡说明写着概率极低，你希望它说话算话。"),
        .init(title: "长篇连载", comment: "这一话还没完？隔壁漫画家已经休刊两回了。"),
        .init(title: "片场熄灯组", comment: "灯光师小声问了一句，咱这片子有结局吗？"),
        .init(title: "工位地缚灵", comment: "别怕，走廊里那个拖着脚步的身影是去拿包的你。"),
        .init(title: "椅子承重奖", comment: "颁奖词很短：这些日子，辛苦你俩了。"),
        .init(title: "夜景老股东", comment: "看了这么多次公司夜景，好歹给个靠窗席。"),
        .init(title: "回家外援", comment: "派拖鞋来接人。它在家里急得左右脚互换。"),
        .init(title: "门禁年度会员", comment: "再刷一次会不会弹出积分商城？随口问问。"),
        .init(title: "夜色超长版", comment: "导演剪辑版已播完，导演的解释版才刚开始。"),
        .init(title: "键盘代班", comment: "键盘说它能自己发光。好，你先走，灯留给它。"),
        .init(title: "电梯守夜人", comment: "空电梯开门的时候，你俩互相吓了一跳。"),
        .init(title: "灯泡证人", comment: "灯泡愿意出庭作证，前提是别传它上早班。"),
        .init(title: "返程加载慢", comment: "回家的路还在，哪怕今天只想打车回去躺着。"),
        .init(title: "时间大碗面", comment: "师傅，续面之前能不能先问一句我还吃得下吗？"),
        .init(title: "超长待机", comment: "设备续航测到这儿，工程师都该拔线了。"),
        .init(title: "夜宵正名", comment: "这顿到底叫什么，交给筷子决定。先吃口热的。"),
        .init(title: "工位退房", comment: "退房时间过了也能走。房卡就是你手里的工牌。"),
        .init(title: "句号保卫战", comment: "本来写了个句号，有人给它接了条尾巴变成逗号。"),
        .init(title: "周报加页", comment: "纸都知道写满了要翻面。人满了也该歇会儿。"),
        .init(title: "板凳自由人", comment: "板凳跟队医说它想轮休。你俩一起申请吧。"),
        .init(title: "夜风快件", comment: "夜风把你的名字念了几遍，最后放在楼下等你。"),
        .init(title: "下班键失联", comment: "失物招领：一枚下班键。认领人请先合上屏幕。"),
        .init(title: "静音退场", comment: "今天不用给谁留一句漂亮的结束语，拿包就好。"),
        .init(title: "时钟特邀嘉宾", comment: "分针绕了一圈又一圈，终于想起来问出场费。"),
        .init(title: "夜猫借火", comment: "连夜猫都问你是不是刚起。你一时没好意思接。"),
        .init(title: "工牌求放假", comment: "工牌翻到了背面。它说今天不想露脸了。"),
        .init(title: "路灯串门", comment: "下楼吧，门口那盏老熟灯想看看你。"),
        .init(title: "延时摄影师", comment: "再剪一段办公延时，素材能比成片还长一辈子。"),
        .init(title: "月亮代打卡", comment: "月亮问要交接什么。我说不用，你俩都该歇了。"),
        .init(title: "暂停有理", comment: "先挪开手，揉一下肩。你不用赢下每一分钟。"),
        .init(title: "回家优先级", comment: "待办里给「回家」置个顶吧，它排得够久了。")
    ])

    static let openers = CopyDeck([
        "这周是你坐班，还是班坐你？",
        "工位有话想说。听听它怎么编。",
        "请双方选手入场：你，和你的下班时间。",
        "陪审团到了。椅子要求回避。",
        "你的下班周刊，封面人物还是你。",
        "如果这周有片尾，字幕会怎么写？",
        "先把分数放一边。来领个称号。",
        "路过的晚风给你留了张小票。",
        "翻翻这周的记录，看工位藏了什么梗。",
        "今天请时钟出庭。",
        "这周过得怎么样？让工牌先发言。",
        "本台记者已抵达键盘旁边。",
        "我们采访了你的椅子。它叹了口气。",
        "你的本周下班画风，点开才知道。",
        "有没有一种可能，晚饭也想见你？",
        "本周回放准备好了，跳过广告都不用。",
        "给这一周起个外号吧。",
        "你负责过日子，小卡负责说两句。",
        "这次的解说员是谁？抽一个。",
        "工位杯周赛，赛后点评即将开始。",
        "看看本周的你在片尾排第几。",
        "一周这么长，值得一个小彩蛋。",
        "本周晚霞收视报告，等你拆封。",
        "周报写过了，这回听听场外观众。",
        "如果门禁会写影评，它会给这周几颗星？",
        "本周收工现场，谁把椅子推上了证人席？",
        "来拆卡，封口是用晚风粘的。",
        "让下班时间给你发一条弹幕。",
        "工牌交了卷，看看批注怎么写。",
        "本周最佳配角提名：一直等你的包。",
        "给日历翻个面，背后藏着一句话。",
        "工位评论区开门了，看看谁抢到前排。"
    ])

    static let loading = CopyDeck([
        ["请工牌入场…", "椅子作证中…", "书记员落笔…"],
        ["正在倒带…", "停在片尾…", "字幕就位…"],
        ["水杯已举手…", "话筒递过去…", "证词已记录…"],
        ["打开慢镜头…", "回看下班线…", "裁判亮牌…"],
        ["呼叫晚霞…", "收到回信…", "正在拆封…"],
        ["翻开菜单…", "称号起锅…", "小卡装盘…"],
        ["请选手落座…", "场外在举牌…", "解说开麦…"],
        ["正在敲门…", "工位应答…", "口供录好了…"],
        ["盖子掀开…", "签筒摇匀…", "签文朝上…"],
        ["电梯抵达…", "关门读秒…", "本周到站…"],
        ["放下唱针…", "副歌响起…", "唱片翻面…"],
        ["晚风取件…", "路灯指路…", "送到手边…"]
    ])

    static let waterEmpty = CopyDeck([
        "杯子在。水在。三方会谈就差你了。",
        "水杯在线等一个嘴。",
        "账本空空，杯子申请先发言。",
        "水壶已通过好友验证。",
        "第一口水还没登上本周片头。",
        "补给点已开放，路过可以来一口。",
        "这周的饮水账，等一笔天使投资。",
        "杯垫说它想参与点正经业务。",
        "水杯端坐如钟。你可以打断它。",
        "首杯虚位以待，报名只需一张嘴。",
        "杯子刷新了好几次战绩。",
        "饮水区暂无战报，前方记者是个杯子。",
        "还没记过水，第一笔写多少都行。",
        "本周的杯赛还在等开球。",
        "账面风平浪静，水面也很配合。",
        "水杯没催。它只是往前挪了两厘米。",
        "这份周记的第一行可以很清澈。",
        "先让水杯混个眼熟。",
        "杯盖已经准备表演开幕式了。",
        "饮水记录还空着，喝过也可以补一笔。"
    ])

    static let waterLogged = CopyDeck([
        "水杯今日有编制了。",
        "这些水都有出场记录。",
        "本周的水戏份挺实在。",
        "水杯表示账目清澈。",
        "杯垫拍了拍自己的胸口。",
        "换算完毕，请当事杯核对。",
        "饮水赛道传来前方战报。",
        "证人水壶点了点头。",
        "这一栏终于有了流动资产。",
        "杯子这周当过主角。",
        "水壶说它的履历可以更新了。",
        "流水账，字面意义的。",
        "这是水杯亲自跑出来的数据。",
        "水一路过关，最终进了周报。",
        "杯盖给本次统计盖了章。",
        "每口水在这里都有个座位。",
        "这段记录适合配一个咕咚音效。",
        "杯子不说话，账本替它说了。",
        "本周液体嘉宾已入场。",
        "喝下去的水，留了一张合影。"
    ])

    static let overtimeLabels = [
        "公司欠你",
        "加时已打",
        "下班已过",
        "工位续杯",
        "加班读秒",
        "下班补时",
        "收工晚点",
        "超时返场",
        "工位续时",
        "加时赛中",
        "下班延时",
        "加班入账"
    ]

    static let waterReminder = CopyDeck([
        "水杯在线等你",
        "来口水，接头暗号是咕咚",
        "杯盖申请开个短会",
        "给水杯一点参与感",
        "嘴巴这边有个补给点",
        "让水壶交一次作业",
        "这口水你俩商量着喝",
        "水杯喊你打个照面",
        "咕咚一声也算回复",
        "请签收一口常温快乐",
        "水已到位，差个主演",
        "喝口水再跟表格讲道理",
        "杯垫同意你拿走杯子",
        "给嗓子放个水花假",
        "路过饮水区，来一口？",
        "水杯希望今天有台词"
    ])

    static let restReminder = CopyDeck([
        "椅子想独处两分钟",
        "眼睛申请看看远景",
        "让光标自己闪一会儿",
        "肩膀想取消置顶",
        "起来看看窗外更新没",
        "腰说这把它想替补",
        "带膝盖出去认认路",
        "键盘现在接受中场休息",
        "眨个眼，慢动作也行",
        "去走廊采个风",
        "屏幕同意你移情窗外",
        "伸个懒腰，算彩排",
        "给脚底板一点戏份",
        "站起来刷新一下视角",
        "鼠标就在这儿，跑不了",
        "让脖子转个小弯"
    ])

    static let offReminder = CopyDeck([
        "下班铃这球算进",
        "电梯发来组队邀请",
        "包说它准备好了",
        "正片完，片尾随你",
        "生活频道开始播了",
        "到站啦，请带上自己",
        "晚饭的主角可以登场了",
        "鞋底请求出战",
        "去吧，门把手自己人",
        "今日工位可以退房",
        "下班键这次是真的",
        "给键盘盖好被子",
        "你的晚上来接班了",
        "工牌该坐冷板凳了",
        "收工，下一幕是生活",
        "门外的风有空见你"
    ])
}

/// 工作日内按半小时取词，卡片、菜单栏和重启后的同一时段始终一致。
enum InfernoShift: Int, CaseIterable {
    case late = 21, depths = 22, overtime = 23, midnight = 24

    static func at(_ date: Date) -> InfernoShift {
        switch Calendar.current.component(.hour, from: date) {
        case Self.late.rawValue: return .late
        case Self.depths.rawValue: return .depths
        case 23: return .overtime
        default: return .midnight
        }
    }

    var captions: [String] {
        switch self {
        case .late:
            return ["走啊，等上菜呢？", "我包都背热了", "不是，你咋还不动", "你俩谁离不开谁",
                    "留这儿等拆迁呢", "你跟公司谈上了？", "公司写你名了？", "行，我坐会儿"]
        case .depths:
            return ["肉体仍在，灵魂失联", "自由仅供参考", "我在地府是双休", "你比我像本地人", "你俩谁是恶魔啊", "阎王问我在哪高就",
                    "年兽都熬走了", "谁把下班剪了？", "我先去求个菩萨", "还得你送观众啊"]
        case .overtime:
            return ["刚来，判了几年？", "哥，你压轴啊？", "你是这儿的地缚灵？", "你是不是有股份",
                    "你等着上台报幕？", "你们还招恶魔吗", "我以为我是坏人", "这盛世如你所熬",
                    "刚来，谁不让走？", "谁给你点的续钟", "不是说最后一版吗", "这班还有售后？",
                    "我退了，你无敌了", "这段也要彩排？", "观众朋友们，他还在", "超时返场了属于是"]
        case .midnight:
            return ["你已经不是昨天的你了", "当前由灵魂代打", "昨天就上了今天的班", "检测到跨服上班",
                    "我又刷到你了", "关注了，蹲个结局", "昨天那位还在吗", "这是连播啊？",
                    "今天刚上班就累了", "直接等早饭吧", "恭喜无缝上班", "两天一夜了哥",
                    "晚安说早了", "我都睡第二觉了", "这班还有下集", "早，还是我"]
        }
    }

    static func caption(at date: Date, workday: Date) -> String {
        let phase = at(date)
        let time = Calendar.current.dateComponents([.hour, .minute], from: date)
        let slot = ((time.hour! + 24 - phase.rawValue) % 24) * 2 + time.minute! / 30
        let day = Calendar.current.ordinality(of: .day, in: .era, for: workday) ?? 0
        let lines = phase.captions
        return lines[(day * 7 + slot) % lines.count]
    }

    // 交互文案按时段独立洗牌，桌面和菜单栏共用一副牌。
    private static let replies = Dictionary(uniqueKeysWithValues: allCases.map { ($0, CopyDeck($0.comments)) })
    // 在预览里点角色不会消耗真实加班时的回复。
    private static let previewReplies = Dictionary(uniqueKeysWithValues: allCases.map { ($0, CopyDeck($0.comments)) })
    func reply(preview: Bool = false) -> String {
        (preview ? Self.previewReplies : Self.replies)[self]!.draw()
    }

    private var comments: [String] {
        switch self {
        case .late:
            return ["我包都背热了。你要是不走，帮我把书包摘了。", "你说收拾一下，怎么收拾的是桌面图标？", "你先忙。我去把刚跟人说的明天见撤回。", "电梯问了三次，我都说你马上到。"]
        case .depths:
            return ["你这强度在我们那儿，得单开一层。", "阎王问我跳槽图啥，我说离家近。现在回不了家。", "年兽说它先走了，明年再来跟你比。", "晚饭吃了吗？算了，先点。我帮你看着表。"]
        case .overtime:
            return ["接下来请欣赏大型魔术《消失的下班时间》。", "我以为我是来折磨你的，入职培训没讲这段啊。", "我妈问我跟谁在一起，我没敢说是个凡人。", "你是在等主持人念到你名字才肯走吗？",
                    "导演，他好像真以为自己能走。", "我在地狱上班都没这么累。", "我以为《难忘今宵》是首歌。", "观众朋友们，零点的钟声即将敲响，他的键盘也是。", "说好的最后一版，怎么还分上下集啊？"]
        case .midnight:
            return ["刚睡醒，你这直播还没结束啊？", "我又回来了。你不走，我不放心。", "我去接今天的你，怎么昨天的你还在？", "我查了，回家的末班车现在叫早班车。", "我不催了。包给我，咱俩一起走。"]
        }
    }
}
