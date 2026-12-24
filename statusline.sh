#!/bin/sh
# Claude Code 状态栏。样式参考 CCometixLine（MIT），配色 Catppuccin Mocha，需要 Nerd Font 字体。
#   模型 · effort | 文件夹 | git 分支 ●有改动 ↑未推送 ↓未拉取 | 上下文 | 缓存倒计时 | 增删行数
#   5h 和 周 限额：进度条上层是已用额度，下层是时间过去了多少
# 缓存倒计时靠 settings.json 里 statusLine.refreshInterval 定时刷新；失效后下一条消息要重新处理全部上下文
# 只读 Claude Code 传进来的数据，不发请求。限额要等会话里第一条回复之后才有。
payload=$(cat)
jq=$(command -v jq || echo /usr/bin/jq)
dir=$(printf '%s' "$payload" | "$jq" -r '.workspace.current_dir // .cwd // ""')
git=$(git --no-optional-locks -C "$dir" status --porcelain=v2 --branch -uno 2>/dev/null)

printf '%s' "$payload" | "$jq" -r --arg git "$git" --arg home "$HOME" --arg cols "${COLUMNS-}" '
  {blue: "137;180;250", lavender: "180;190;254", sky: "116;199;236", green: "166;227;161",
   yellow: "249;226;175", red: "243;139;168", mauve: "203;166;247", peach: "250;179;135",
   text: "205;214;244", muted: "108;112;134", track: "69;71;90", time: "186;194;222"} as $c
  | def fg($n): "\u001b[38;2;\($c[$n])m\(.)\u001b[0m";
  def width: gsub("\u001b\\[[0-9;]*m"; "") | explode
    | map(if . >= 11904 and . < 57344 then 2 else 1 end) | add // 0;
  def clamp($lo; $hi): if . < $lo then $lo elif . > $hi then $hi else . end;
  def tokens: if . >= 1000000 then "\(. / 100000 | round / 10)M"
    elif . >= 1000 then "\(. / 1000 | round)k" else tostring end;
  def cells($n): . as $p | if $p <= 0 then 0 else ($p / 100 * $n | round | clamp(1; $n)) end;
  # 每格用 ▀：前景色画上层，背景色画下层
  def pace($used; $spent; $color): 10 as $n | ($used | cells($n)) as $u | ($spent | cells($n)) as $s
    | [range($n) | "\u001b[38;2;\($c[if . < $u then $color else "track" end]);48;2;\($c[if . < $s then "time" else "track" end])m▀"]
    | join("") + "\u001b[0m";
  def limit($name; $window; $weekly): if .used_percentage == null then empty else
    now as $now | (.resets_at // 0) as $reset
    | (if $reset > 0 and $reset <= $now then 0 else .used_percentage end) as $used
    | (if $reset > $now then (1 - ($reset - $now) / $window) * 100 | clamp(0; 100) else 0 end) as $spent
    | (($used - $spent) | round) as $diff
    | (if $used >= 90 then "red" elif $used >= 70 or $diff > 10 then "yellow" else "blue" end) as $color
    | ("\uf017 \($name) " | fg($color)) + pace($used; $spent; $color) + (" \($used | round)%" | fg($color))
      + (if $reset <= 0 then "" elif $reset <= $now then " · 已重置" | fg("muted") else
          (" · " | fg("muted")) + ((if $weekly then
              "周" + ["日", "一", "二", "三", "四", "五", "六"][$reset | strflocaltime("%w") | tonumber] + " "
            else "" end) + ($reset | strflocaltime("%H:%M")) | fg("text"))
        end) end;
  def cache: if . == null or .caching_observed == false or .expires_at == null then empty else
    (.expires_at - now | floor) as $left | (if .ttl == "1h" then 300 else 60 end) as $soon
    | if $left <= 0 then "\uf252 缓存已失效" | fg("yellow")
      else "\uf252 缓存 \($left / 60 | ceil) 分" | fg(if $left < $soon then "yellow" else "sky" end) end end;
  def git_item: ($git | split("\n")) as $l
    | if $git == "" then empty else
      ([$l[] | select(startswith("# branch.head ")) | .[14:]][0] // "") as $head
      | ([$l[] | select(startswith("# branch.oid ")) | .[13:20]][0] // "") as $oid
      | ([$l[] | select(startswith("# branch.ab ")) | .[12:] | split(" ") | map(tonumber)][0] // [0, 0]) as $ab
      | ("\udb80\udea2 " + (if $head == "(detached)" then $oid else $head end) | fg("sky"))
        + (if any($l[]; . != "" and (startswith("#") | not)) then " ●" | fg("yellow") else "" end)
        + (if $ab[0] > 0 then " ↑\($ab[0])" | fg("sky") else "" end)
        + (if $ab[1] < 0 then " ↓\(-$ab[1])" | fg("peach") else "" end) end;
  (" | " | fg("muted")) as $sep | (" · " | fg("muted")) as $dot
  | (if $cols | test("^[0-9]+$") then ($cols | tonumber) - 4 else 1000 end) as $max
  # 放不下时在条目之间换行
  | def wrap: reduce .[] as $i ([]; if length > 0 and ((.[-1] + $sep + $i) | width) <= $max
      then .[-1] += $sep + $i else . + [$i] end) | .[];
  (.workspace.current_dir // .cwd // "") as $dir | (.context_window // {}) as $ctx
  | ($ctx.used_percentage // 0) as $p
  | (if $p >= 90 then "red" elif $p >= 70 then "yellow" else "mauve" end) as $pc
  | ($ctx.current_usage // {} | (.input_tokens // 0) + (.cache_creation_input_tokens // 0) + (.cache_read_input_tokens // 0)) as $t
  | ([ ("✻ " + (.model.display_name // .model.id // "?") | fg("lavender"))
         + (if .effort.level then $dot + (.effort.level | (.[:1] | ascii_upcase) + .[1:] | fg("lavender")) else "" end)
         + (if .fast_mode then " \uf0e7" | fg("yellow") else "" end),
       ("\uf07b " | fg("yellow")) + ((if $dir == $home then "~" else ($dir | split("/") | last // "/") end) | fg("green")),
       git_item,
       ("\uf1c0 \($p | round)%" | fg($pc))
         + (if $ctx.context_window_size then $dot + ($t | tokens | fg($pc)) else "" end),
       (.prompt_cache | cache),
       ((.cost.total_lines_added // 0) as $a | (.cost.total_lines_removed // 0) as $r
         | if $a + $r > 0 then ("+\($a) " | fg("green")) + ("-\($r)" | fg("red")) else empty end)
     ] | wrap),
    ([ (.rate_limits.five_hour // {} | limit("5h"; 18000; false)),
       (.rate_limits.seven_day // {} | limit("周"; 604800; true)) ] | wrap)'
