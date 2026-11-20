local platform = require('utils.platform')

local options = {
   default_prog = {},
   launch_menu = {},
}

if platform.is_win then
   -- 本机未安装 WSL，默认改用 Windows PowerShell。
   -- 若以后装了 PowerShell 7，把下面的 powershell.exe 换成 pwsh.exe 即可。
   options.default_prog = { 'powershell.exe', '-NoLogo' }
   options.launch_menu = {
      { label = 'PowerShell', args = { 'powershell.exe', '-NoLogo' } },
      { label = 'Command Prompt', args = { 'cmd.exe' } },
      { label = 'Git Bash', args = { 'C:\\Program Files\\Git\\bin\\bash.exe', '-l', '-i' } },
      -- 原配置是 `wsl.exe ssh 225`。Windows 的 ~/.ssh/config（chezmoi-hosts）里
      -- 没有名为 225 的 Host，直接照搬会解析失败，所以这里换成已定义的 mw
      -- （10.205.1.11，走 WireGuard）。需要 225 的话写进 ~/.ssh/config.d/local。
      { label = 'ssh:mw', args = { 'ssh.exe', 'mw' } },
   }
elseif platform.is_mac then
   options.default_prog = { 'zsh', '-l' }
   options.launch_menu = {
      { label = 'Bash', args = { 'bash', '-l' } },
      { label = 'Zsh', args = { 'zsh', '-l' } },
   }
elseif platform.is_linux then
   options.default_prog = { 'fish', '-l' }
   options.launch_menu = {
      { label = 'Bash', args = { 'bash', '-l' } },
      { label = 'Fish', args = { 'fish', '-l' } },
      { label = 'Zsh', args = { 'zsh', '-l' } },
   }
end

return options
