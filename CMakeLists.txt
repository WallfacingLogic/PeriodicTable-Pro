cmake_minimum_required(VERSION 3.16)

# STATIC_QT=ON 时使用静态 CRT (/MT) 链接静态 Qt，产出零依赖单文件 exe
option(STATIC_QT "Link against a static Qt build with static CRT" OFF)
if(STATIC_QT AND MSVC)
    set(CMAKE_MSVC_RUNTIME_LIBRARY "MultiThreaded$<$<CONFIG:Debug>:Debug>")
endif()

project(PeriodicTable VERSION 1.0.0 LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_AUTOMOC ON)
set(CMAKE_AUTORCC ON)
set(CMAKE_AUTOUIC ON)

if(NOT CMAKE_BUILD_TYPE AND NOT CMAKE_CONFIGURATION_TYPES)
    set(CMAKE_BUILD_TYPE Release CACHE STRING "Build type" FORCE)
endif()

find_package(Qt6 REQUIRED COMPONENTS Core Gui Widgets)

set(PROJECT_SOURCES
    main.cpp
    mainwindow.cpp
    mainwindow.h
    applog.cpp
    applog.h
    elementdata.cpp
    elementdata.h
    periodictablewidget.cpp
    periodictablewidget.h
    elementdetailpanel.cpp
    elementdetailpanel.h
    glassstyle.cpp
    glassstyle.h
    titlebar.cpp
    titlebar.h
    resources.qrc
)

if(WIN32)
    # Windows 版本信息资源（产品名/版本/版权）
    list(APPEND PROJECT_SOURCES resources/app.rc)
endif()

add_executable(${PROJECT_NAME} ${PROJECT_SOURCES})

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
if(CMAKE_CXX_COMPILER_ID MATCHES "GNU|Clang")
    target_compile_options(${PROJECT_NAME} PRIVATE $<$<CONFIG:Release>:-O3>)
    target_compile_options(${PROJECT_NAME} PRIVATE $<$<CONFIG:Release>:-march=native>)
    target_compile_options(${PROJECT_NAME} PRIVATE $<$<CONFIG:Release>:-flto=auto>)
    target_link_options(${PROJECT_NAME} PRIVATE $<$<CONFIG:Release>:-flto=auto>)
endif()

include(GNUInstallDirs)
install(TARGETS ${PROJECT_NAME} RUNTIME DESTINATION ${CMAKE_INSTALL_BINDIR})
