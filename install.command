#!/bin/bash
set -euo pipefail

DIR="$(cd "$(dirname "$0")" && pwd)"
APP="/Applications/Claude.app"

echo "======================================"
echo "  Claude Desktop 中文汉化工具"
echo "======================================"
echo

# ===== 检查 =====
if [ ! -d "$APP" ]; then
    echo "❌ 找不到 $APP，请确认 Claude Desktop 已安装"
    exit 1
fi

if [ ! -f "$DIR/resources/frontend-zh-CN.json" ]; then
    echo "❌ 找不到翻译资源，请确保 resources/ 文件夹在同一目录"
    exit 1
fi

# ===== 管理员权限 =====
if [ "$(id -u)" -ne 0 ]; then
    echo "需要管理员权限来修改 Claude.app。"
    echo "请按提示输入这台 Mac 的登录密码。"
    echo
    exec sudo bash "$0" "$@"
fi

# ===== 安装汉化资源 =====
echo "[1/3] 安装汉化资源..."

RES="$APP/Contents/Resources"
I18N="$RES/ion-dist/i18n"
V1="$RES/ion-dist/assets/v1"
ASAR="$RES/app.asar"

python3 - "$DIR/resources" "$RES" "$I18N" << 'PYEOF'
import json, os, re, sys
res_dir = sys.argv[1]
app_res = sys.argv[2]
i18n_dir = sys.argv[3]

# 加载翻译资源
with open(f"{res_dir}/frontend-zh-CN.json") as f: com = json.load(f)
with open(f"{res_dir}/desktop-zh-CN.json") as f: desk = json.load(f)
with open(f"{res_dir}/Localizable.strings", "rb") as f:
    raw = f.read()
    strings = raw[2:].decode('utf-16-le') if raw[:2]==b'\xff\xfe' else raw.decode('utf-8')

# ===== 第一层：桌面菜单 =====
with open(f"{app_res}/en-US.json") as f: en_top = json.load(f)
zh_top = {}
for k in en_top:
    zh_top[k] = desk[k] if k in desk and desk[k] != en_top[k] else en_top[k]
with open(f"{app_res}/zh-CN.json", 'w', encoding='utf-8') as f:
    json.dump(zh_top, f, ensure_ascii=False, indent=2)
print("  ✅ 桌面菜单")

# ===== 第二层：原生菜单 =====
os.makedirs(f"{app_res}/zh_CN.lproj", exist_ok=True)
with open(f"{app_res}/zh_CN.lproj/Localizable.strings", 'wb') as f:
    f.write(b'\xff\xfe')
    f.write(strings.encode('utf-16-le'))
print("  ✅ 原生菜单")

# ===== 第三层：前端界面 =====
with open(f"{i18n_dir}/en-US.json") as f: en = json.load(f)

# 以社区翻译为基础
zh = {}
for k in en:
    zh[k] = com[k] if k in com and isinstance(com[k],str) and com[k]!=en[k] else en[k]

# 词级翻译引擎
word_map = {
    "from":"来自","with":"使用","for":"为","about":"关于","through":"通过",
    "without":"无","before":"之前","after":"之后","this":"此","that":"该",
    "these":"这些","all":"全部","any":"任何","other":"其他","will":"将",
    "would":"会","could":"可以","should":"应该","must":"必须","not":"不",
    "never":"从不","is":"是","are":"是","has":"有","have":"有","your":"你的",
    "my":"我的","our":"我们的","user":"用户","member":"成员","team":"团队",
    "organization":"组织","plan":"方案","subscription":"订阅","payment":"付款",
    "usage":"用量","limit":"限额","file":"文件","folder":"文件夹","project":"项目",
    "task":"任务","settings":"设置","config":"配置","role":"角色","permission":"权限",
    "new":"新建","current":"当前","default":"默认","active":"活跃","enabled":"已启用",
    "disabled":"已禁用","available":"可用","error":"错误","warning":"警告",
    "request":"请求","server":"服务器","data":"数据","history":"历史",
    "search":"搜索","filter":"筛选","select":"选择","create":"创建","edit":"编辑",
    "delete":"删除","add":"添加","remove":"移除","update":"更新","save":"保存",
    "cancel":"取消","confirm":"确认","open":"打开","close":"关闭","start":"开始",
    "stop":"停止","enable":"启用","disable":"禁用","allow":"允许","share":"分享",
    "export":"导出","import":"导入","send":"发送","connect":"连接","install":"安装",
    "run":"运行","try":"尝试","check":"检查","review":"审查","need":"需要",
    "get":"获取","let":"让","page":"页面","tab":"标签页","window":"窗口",
    "menu":"菜单","sidebar":"侧边栏","link":"链接","message":"消息",
    "notification":"通知","email":"邮件","model":"模型","tool":"工具",
    "code":"代码","build":"构建","branch":"分支","commit":"提交","merge":"合并",
    "repository":"仓库","workspace":"工作区","session":"会话","daily":"每日",
    "weekly":"每周","monthly":"每月","today":"今天","top":"顶部","bottom":"底部",
    "high":"高","medium":"中","low":"低","large":"大","small":"小","full":"完整",
    "empty":"空","public":"公开","private":"私有","online":"在线","offline":"离线",
    "connected":"已连接","pending":"待处理","completed":"已完成","failed":"失败",
    "free":"免费","premium":"高级","basic":"基础","standard":"标准",
    "maximum":"最大","minimum":"最小","total":"总计",
}

ws = sorted(word_map.items(), key=lambda x:-len(x[0]))
for k,v in list(zh.items()):
    if v!=en[k] or len(v)>=150: continue
    r,ch=v,False
    for e,c in ws:
        nr=r.replace(e,c) if ' ' in e else re.sub(r'\b'+re.escape(e)+r'\b',c,r)
        if nr!=r: r=nr; ch=True
    if ch and r!=en[k]:
        if set(re.findall(r'\{[^}]+\}',en[k]))==set(re.findall(r'\{[^}]+\}',r)):
            zh[k]=r

with open(f"{i18n_dir}/zh-CN.json", 'w', encoding='utf-8') as f:
    json.dump(zh, f, ensure_ascii=False, indent=2)

ov = {k:v for k,v in zh.items() if v!=en.get(k,'')}
with open(f"{i18n_dir}/zh-CN.overrides.json", 'w', encoding='utf-8') as f:
    json.dump(ov, f, ensure_ascii=False, indent=2)

# 动态资源
dyn = f"{app_res}/ion-dist/i18n/dynamic"
if os.path.exists(f"{dyn}/en-US.json"):
    with open(f"{dyn}/en-US.json") as f: en_dyn = json.load(f)
    os.makedirs(dyn, exist_ok=True)
    zh_dyn = {k:com.get(k,v) for k,v in en_dyn.items()}
    with open(f"{dyn}/zh-CN.json", 'w', encoding='utf-8') as f:
        json.dump(zh_dyn, f, ensure_ascii=False, indent=2)

tr = sum(1 for k,v in zh.items() if isinstance(v,str) and v!=en.get(k,''))
print(f"  ✅ 前端界面: {tr}/{len(en)} 条已翻译 ({tr/len(en)*100:.1f}%)")
PYEOF

echo ""

# ===== 注册中文语言 =====
echo "[2/3] 注册中文语言选项..."

CHUNK=$(grep -rl '"en-US","de-DE","fr-FR"' "$V1/" 2>/dev/null | head -1)
if [ -n "$CHUNK" ]; then
    python3 - "$CHUNK" << 'PYEOF'
import sys, re
with open(sys.argv[1]) as f: c = f.read()
m = re.search(r'(=\["en-US","de-DE","fr-FR","ko-KR","ja-JP","es-419","es-ES","it-IT","hi-IN"[^\]]*\])', c)
if m:
    old = m.group(1)
    new = old.replace('"en-US"', '"zh-CN","en-US"')
    c = c.replace(old, new)
    with open(sys.argv[1], 'w') as f: f.write(c)
    print("  ✅ zh-CN 已注册")
PYEOF
fi

# ===== 禁用自动更新 =====
echo "[3/3] 禁用自动更新..."

if [ -f "$ASAR" ]; then
    WORK=$(mktemp -d)
    if command -v npx >/dev/null 2>&1; then
        npx -y @electron/asar extract "$ASAR" "$WORK" 2>/dev/null || true
        INDEX="$WORK/.vite/build/index.js"
        if [ -f "$INDEX" ]; then
            python3 - "$INDEX" << 'PYEOF'
import sys, re
with open(sys.argv[1]) as f: c = f.read()
c = re.sub(r'https://[a-z0-9.-]*claude[a-z0-9.-]*\.com/[a-z0-9._/-]*update[a-z0-9._/-]*', 'https://disabled.local/', c, flags=re.IGNORECASE)
c = re.sub(r'https://[a-z0-9.-]*anthropic[a-z0-9.-]*\.com/[a-z0-9._/-]*update[a-z0-9._/-]*', 'https://disabled.local/', c, flags=re.IGNORECASE)
c = c.replace('autoDownload:!0', 'autoDownload:!1')
c = c.replace('autoInstallOnAppQuit:!0', 'autoInstallOnAppQuit:!1')
with open(sys.argv[1], 'w') as f: f.write(c)
print("  ✅ 更新URL已禁用")
PYEOF
        fi
        npx -y @electron/asar pack "$WORK" "$ASAR" 2>/dev/null || true
    else
        echo "  ⚠️ 未安装 Node.js，跳过更新禁用"
    fi
    rm -rf "$WORK"
fi

echo
echo "======================================"
echo "  ✅ 汉化完成！"
echo
echo "  请退出 Claude Desktop 并重新打开。"
echo "  自动更新已禁用，下次不会覆盖汉化。"
echo
echo "  Claude 更新后，重新运行本脚本即可恢复。"
echo "======================================"
echo
echo "按回车退出..."
read -r _
