cmake_minimum_required(VERSION 3.10)
project(setereinos CXX)

add_library(setereinos SHARED jni/terrain.cpp)
target_include_directories(setereinos PRIVATE jni)
set_target_properties(setereinos PROPERTIES CXX_STANDARD 17)

# Copia o .so para a pasta de libs do APK (arm64-v8a + armeabi-v7a)
install(TARGETS setereinos LIBRARY DESTINATION lib/arm64-v8a)
