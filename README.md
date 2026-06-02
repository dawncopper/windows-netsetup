# Windows 网络设置工具

一个适用于 Windows 7/10/11 的批处理脚本，用于快速切换网络配置（DHCP 自动获取 / 静态 IP）。

## 功能特性

- ✅ **多网卡支持** - 检测所有已连接网卡，可自由选择操作目标
- ✅ **DHCP 自动获取** - 一键切换为自动获取 IP 地址
- ✅ **静态 IP 配置** - 支持单网卡多 IP 地址设置
- ✅ **实时状态显示** - 主界面显示当前网络状态、IP 地址和网卡名称
- ✅ **多目标检测** - 支持配置多个检测目标地址，逐一检测连通性
- ✅ **Win7/10/11 通用** - 兼容多个 Windows 版本
- ✅ **管理员自动申请** - 自动检测并以管理员权限运行

## 文件说明

```
netsetup.bat    # 主程序（网络设置工具）
config.ini      # 配置文件（静态 IP 设置）
README.md       # 使用说明
```

## 使用方法

### 1. 配置文件

编辑 `config.ini` 文件，设置你的静态 IP 参数：

```ini
; 网络配置文件
; 支持多IP设置，多个IP用逗号分隔
[StaticIP]
IP=192.168.1.100,192.168.1.101
Mask=255.255.255.0
Gateway=192.168.1.1
DNS1=223.5.5.5
DNS2=114.114.114.114

; 网络检测目标地址（支持多个，用逗号分隔）
[Check]
Target=223.5.5.5,114.114.114.114,192.168.1.1
```

**配置说明：**
- `IP` - 支持多个 IP，用逗号分隔。第一个 IP 为主 IP（带网关），其余为附加 IP
- `Mask` - 子网掩码
- `Gateway` - 默认网关（只应用到主 IP）
- `DNS1/DNS2` - 首选/备用 DNS 服务器
- `Target` - 网络检测目标，支持多个地址，用逗号分隔

### 2. 运行程序

双击运行 `netsetup.bat`，程序会自动申请管理员权限。

### 3. 菜单选项

```
============================================
         Network Setup Tool
============================================

  Current Status: DHCP (Auto)
  IP Address:     192.168.1.5
  Adapter:        以太网

--------------------------------------------

  [1] DHCP - Auto Obtain IP
  [2] Static IP from config.ini
  [3] Show Current Network Config
  [4] Select Adapter
  [5] Exit

============================================
```

- **选项 1** - 切换为 DHCP 自动获取 IP
- **选项 2** - 从 config.ini 读取并应用静态 IP（支持多 IP）
- **选项 3** - 显示完整网络配置（ipconfig /all）
- **选项 4** - 选择网卡（多网卡场景下使用）
- **选项 5** - 退出程序

### 4. 多网卡选择

如果系统有多个已连接的网卡，选择菜单选项 4 可以切换操作目标：

```
============================================
         Select Network Adapter
============================================

  [1] 以太网
  [2] Wi-Fi
  [3] VMware Network Adapter

  [0] Back to Main Menu

============================================
```

## 多 IP 配置示例

### 场景 1：单网卡多 IP

为单个网卡配置多个 IP 地址（常用于服务器多站点场景）：

```ini
[StaticIP]
IP=192.168.1.100,192.168.1.101,192.168.1.102
Mask=255.255.255.0
Gateway=192.168.1.1
DNS1=223.5.5.5
DNS2=114.114.114.114
```

配置后，网卡将拥有：
- 主 IP: 192.168.1.100（带网关 192.168.1.1）
- 附加 IP 1: 192.168.1.101
- 附加 IP 2: 192.168.1.102

### 场景 2：多目标检测

配置多个检测目标，确保网络连通性检测更全面：

```ini
[Check]
Target=223.5.5.5,114.114.114.114,192.168.1.1,8.8.8.8
```

检测时会依次 ping 这些地址，显示每个目标的连通状态。

## 系统要求

- Windows 7 / Windows 10 / Windows 11
- PowerShell 3.0+（用于 DHCP 状态检测，Win7 需安装）
- 管理员权限（程序会自动申请）

## Win7 兼容性说明

Windows 7 默认可能只有 PowerShell 2.0，而 DHCP 状态检测需要 PowerShell 3.0+。

**解决方案：**
1. 安装 [Windows Management Framework 4.0](https://www.microsoft.com/download/details.aspx?id=40855)（包含 PowerShell 4.0）
2. 或者忽略状态显示，DHCP/静态 IP 切换功能本身不受影响

## 技术说明

### 检测逻辑

- **网卡检测**：使用 `wmic nic where "NetConnectionStatus=2"` 获取所有活动网卡
- **DHCP 检测**：使用 PowerShell `Win32_NetworkAdapter` 通过 `NetConnectionID` 匹配网卡，再通过 `Index` 关联到 `Win32_NetworkAdapterConfiguration` 获取 DHCP 状态
- **IP 配置**：使用 `netsh interface ip` 命令设置网络参数
- **多 IP 设置**：使用 `netsh interface ip add address` 添加附加 IP

### 编码说明

- 批处理文件使用 GBK 编码（936）以确保中文显示正常
- 配置文件使用 UTF-8 编码

## 许可证

MIT License

## 更新日志

### v1.1
- 新增多网卡选择功能
- 新增单网卡多 IP 设置支持
- 新增多目标地址检测
- 修复 DHCP 状态检测逻辑（通过 NetConnectionID 正确匹配网卡）

### v1.0
- 初始版本
- 支持 DHCP/静态 IP 切换
- 支持网络连通性检测
- 支持实时状态显示
