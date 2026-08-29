cmake_minimum_required(VERSION 3.20)
project(DesktopAvatarRuntime VERSION 1.0.0 LANGUAGES C CXX OBJC OBJCXX)

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
option(DESKTOP_TOY_WITH_COCOS2DX "Build the Cocos2d-x sprite renderer" OFF)

add_library(desktop_toy_core STATIC
    engine/src/CharacterRuntime.cpp
)
target_include_directories(desktop_toy_core PUBLIC engine/include)

if(DESKTOP_TOY_WITH_COCOS2DX)
    if(NOT DEFINED ENV{COCOS2DX_ROOT})
        message(FATAL_ERROR "Set COCOS2DX_ROOT to the official cocos2d-x v4 checkout")
    endif()
    set(COCOS2DX_ROOT_PATH "$ENV{COCOS2DX_ROOT}")
    set(COCOS2DX_DISABLE_PCH ON CACHE BOOL "Avoid mixed C++/Objective-C++ PCH failures on current macOS SDKs")
    set(CMAKE_MODULE_PATH "${COCOS2DX_ROOT_PATH}/cmake/Modules")
    include(CocosBuildSet)
    add_subdirectory("${COCOS2DX_ROOT_PATH}/cocos" "${CMAKE_BINARY_DIR}/cocos/core")
    add_library(desktop_toy_cocos STATIC engine/src/CocosCharacterLayer.cpp)
    target_include_directories(desktop_toy_cocos PUBLIC engine/include "${COCOS2DX_ROOT_PATH}")
    target_compile_definitions(desktop_toy_cocos PUBLIC DESKTOP_TOY_WITH_COCOS2DX=1)
    target_link_libraries(desktop_toy_cocos PUBLIC desktop_toy_core cocos2d)
endif()

enable_testing()
add_executable(desktop_toy_core_tests engine/tests/CharacterRuntimeTests.cpp)
target_link_libraries(desktop_toy_core_tests PRIVATE desktop_toy_core)
add_test(NAME desktop_toy_core_tests COMMAND desktop_toy_core_tests)
