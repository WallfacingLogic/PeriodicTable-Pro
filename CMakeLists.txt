cmake_minimum_required(VERSION 3.16)

# STATIC_QT=ON 时使用静态 CRT (/MT) 链接静态 Qt，产出零依赖单文件 exe
option(STATIC_QT "Link against a static Qt build with static CRT" OFF)
if(STATIC_QT AND MSVC)
    set(CMAKE_MSVC_RUNTIME_LIBRARY "MultiThreaded$<$<CONFIG:Debug>:Debug>")
endif()

project(PeriodicTable VERSION 1.0.6 LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_AUTOMOC ON)
set(CMAKE_AUTORCC ON)
set(CMAKE_AUTOUIC ON)

if(NOT CMAKE_BUILD_TYPE AND NOT CMAKE_CONFIGURATION_TYPES)
    set(CMAKE_BUILD_TYPE Release CACHE STRING "Build type" FORCE)
endif()

find_package(Qt6 REQUIRED COMPONENTS Core Gui Widgets)

# ---------- 源码按模块分组 ----------
set(CORE_SOURCES
    src/core/applog.cpp
    src/core/applog.h
    src/core/elementdata.cpp
    src/core/elementdata.h
)
set(UI_SOURCES
    src/ui/mainwindow.cpp
    src/ui/mainwindow.h
    src/ui/periodictablewidget.cpp
    src/ui/periodictablewidget.h
    src/ui/elementdetailpanel.cpp
    src/ui/elementdetailpanel.h
    src/ui/glassstyle.cpp
    src/ui/glassstyle.h
    src/ui/titlebar.cpp
    src/ui/titlebar.h
)
set(APP_SOURCES
    src/main.cpp
    resources/resources.qrc
)

set(PROJECT_SOURCES ${CORE_SOURCES} ${UI_SOURCES} ${APP_SOURCES})

if(WIN32)
    # Windows 版本信息资源（产品名/版本/版权）
    list(APPEND PROJECT_SOURCES resources/app.rc)
endif()

add_executable(${PROJECT_NAME} ${PROJECT_SOURCES})

# 头文件搜索路径：各模块目录
target_include_directories(${PROJECT_NAME} PRIVATE
    src
    src/core
    src/ui
    resources
)

# 静态 Qt 需要匹配的静态 CRT；同时清理 /MD（含 AUTOMOC 生成文件）
if(STATIC_QT AND MSVC)
    get_target_property(_copts ${PROJECT_NAME} COMPILE_OPTIONS)
    if(NOT _copts OR _copts MATCHES "NOTFOUND")
        set(_copts "")
    endif()
    list(REMOVE_ITEM _copts "/MD" "-MD" "/MDd" "-MDd" "/MTd")
    list(APPEND _copts "/MT" "/O2" "/Ob2" "/Oi" "/Oy" "/GL")
    set_target_properties(${PROJECT_NAME} PROPERTIES COMPILE_OPTIONS "${_copts}")
    target_link_options(${PROJECT_NAME} PRIVATE "/LTCG:INCREMENTAL")
endif()

target_link_libraries(${PROJECT_NAME} PRIVATE Qt6::Core Qt6::Gui Qt6::Widgets)

if(UNIX AND NOT APPLE)
    target_link_libraries(${PROJECT_NAME} PRIVATE ${CMAKE_DL_LIBS})
endif()

set_target_properties(${PROJECT_NAME} PROPERTIES
    WIN32_EXECUTABLE ON
    MACOSX_BUNDLE ON
    CXX_STANDARD 17
)

# 发布优化
#
# 绝对不要用 -march=native。构建机是 i5-13500H（支持 AVX2/BMI/FMA），
# native 会把这台机器专属的指令编进二进制，拿到老机器上直接 SIGILL：
#   实测 qemu -cpu Nehalem 运行 -> Illegal instruction (rc=132)
# 老统信 UOS 的办公机大量是 Haswell 之前或国产低功耗平台，必须用基线。
#
# 基线选 x86-64（SSE2，2003 年起所有 x86_64 CPU 都有），不用 v2/v3：
# 这是 UI 程序，瓶颈在绘制不在 SIMD，基线带来的性能差异可以忽略。
if(CMAKE_CXX_COMPILER_ID MATCHES "GNU|Clang")
    target_compile_options(${PROJECT_NAME} PRIVATE $<$<CONFIG:Release>:-O3>)
    target_compile_options(${PROJECT_NAME} PRIVATE $<$<CONFIG:Release>:-march=x86-64>)
    target_compile_options(${PROJECT_NAME} PRIVATE $<$<CONFIG:Release>:-mtune=generic>)
    target_compile_options(${PROJECT_NAME} PRIVATE $<$<CONFIG:Release>:-flto=auto>)
    target_link_options(${PROJECT_NAME} PRIVATE $<$<CONFIG:Release>:-flto=auto>)
endif()

include(GNUInstallDirs)
install(TARGETS ${PROJECT_NAME} RUNTIME DESTINATION ${CMAKE_INSTALL_BINDIR})
