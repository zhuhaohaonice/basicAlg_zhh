# --------------------------------------------------------
# Universal Out-of-Tree Makefile
# 适配任意文件夹名称、支持移动工程
# --------------------------------------------------------

# 【核心修改 1】自动获取当前 Makefile 所在的绝对路径
# 无论你把文件夹改成什么名字，PROJECT_ROOT 永远指向当前目录
PROJECT_ROOT := $(abspath $(CURDIR))

# 1. 基础路径配置 (ATF 路径建议保持相对稳定，或者通过环境变量传入)
OPTEE_ROOT ?= $(HOME)/ATF

# 2. SDK 路径配置
BR_HOST_DIR := $(OPTEE_ROOT)/out-br/host
SYSROOT_DIR := $(BR_HOST_DIR)/aarch64-buildroot-linux-gnu/sysroot
CROSS_COMPILE := $(BR_HOST_DIR)/bin/aarch64-linux-gnu-

# SDK Paths
TA_DEV_KIT_DIR := $(OPTEE_ROOT)/optee_os/out/arm/export-ta_arm64
OPTEE_CLIENT_EXPORT := $(SYSROOT_DIR)/usr

# 3. 项目内部路径 (全部基于 PROJECT_ROOT 动态计算)
HOST_DIR := $(PROJECT_ROOT)/host
TA_DIR   := $(PROJECT_ROOT)/ta
OUT_DIR  := $(PROJECT_ROOT)/out

# 4. 自动推导输出的可执行文件名 (可选)
# 如果你想让可执行文件名也跟随文件夹名字变，可以用下面这就话：
# BINARY_NAME := $(notdir $(PROJECT_ROOT))
# 但通常为了测试脚本稳定，我们固定叫 basicAlgUse
BINARY_NAME := basicAlgUse

.PHONY: all clean ta ca prepare check_env

all: check_env prepare ta ca

# 【辅助功能】检查环境，防止路径错误导致莫名其妙的编译失败
check_env:
	@if [ ! -d "$(TA_DEV_KIT_DIR)" ]; then \
		echo "Error: TA SDK not found at $(TA_DEV_KIT_DIR)"; \
		echo "Please check if OPTEE_ROOT is correct."; \
		exit 1; \
	fi
	@if [ ! -f "$(CROSS_COMPILE)gcc" ]; then \
		echo "Error: Compiler not found at $(CROSS_COMPILE)gcc"; \
		exit 1; \
	fi

prepare:
	@mkdir -p $(OUT_DIR)

# --------------------------------------------------------
# 编译 CA
# --------------------------------------------------------
ca:
	@echo "Building CA in: $(PROJECT_ROOT)"
	$(CROSS_COMPILE)gcc \
		--sysroot=$(SYSROOT_DIR) \
		-I$(HOST_DIR)/include \
		-I$(TA_DIR)/include \
		-I$(OPTEE_CLIENT_EXPORT)/include \
		-L$(OPTEE_CLIENT_EXPORT)/lib \
		-o $(OUT_DIR)/$(BINARY_NAME) \
		$(HOST_DIR)/CryptoVerifyCaTest.c \
		$(HOST_DIR)/CryptoVerifyCa.c \
		$(HOST_DIR)/CryptoVerifyCaDebug.c \
		-lteec -lpthread
	@echo "CA Build Done: $(OUT_DIR)/$(BINARY_NAME)"

# --------------------------------------------------------
# 编译 TA
# --------------------------------------------------------
ta:
	@echo "Building TA in: $(PROJECT_ROOT)"
	@$(MAKE) -C $(TA_DIR) \
		CROSS_COMPILE=$(CROSS_COMPILE) \
		O=$(OUT_DIR)/ta \
		TA_DEV_KIT_DIR=$(TA_DEV_KIT_DIR)
	@cp $(OUT_DIR)/ta/*.ta $(OUT_DIR)/
	@echo "TA Build Done: $(OUT_DIR)/*.ta"

clean:
	rm -rf $(OUT_DIR)
	@echo "Cleaned output directory."
	# 【核心修改 2】尝试清理 TA 源码目录可能残留的临时文件 (可选)
	# @$(MAKE) -C $(TA_DIR) clean TA_DEV_KIT_DIR=$(TA_DEV_KIT_DIR) 2>/dev/null || true