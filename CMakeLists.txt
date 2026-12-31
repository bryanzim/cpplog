cmake_minimum_required(VERSION 3.24)

# CPPLOG_BUILD_ALL configures four inner builds (MSVC and Clang, x86 and x64).
# Each inner build includes this file again with CPPLOG_BUILD_ALL left OFF.
option(CPPLOG_BUILD_ALL "Build x86 and x64 cpplog with both MSVC and Clang" OFF)

if(CPPLOG_BUILD_ALL)
	project(dechamps_cpplog LANGUAGES NONE)
	include("${CMAKE_CURRENT_SOURCE_DIR}/cmake/MatrixBuild.cmake")
	return()
endif()

project(dechamps_cpplog LANGUAGES C CXX)

if(NOT WIN32)
	message(FATAL_ERROR "dechamps_cpplog builds on Windows.")
endif()

if(NOT MSVC)
	message(FATAL_ERROR
		"dechamps_cpplog builds with MSVC or clang-cl (the Visual Studio ClangCL toolset). "
		"Configure with the Visual Studio generator, or pass -T ClangCL for Clang.")
endif()

# /std:c++latest and /std:clatest are the newest modes MSVC and this clang-cl share.
# Named /std:c++23 is ignored by clang-cl 22, and MSVC has no /std:c23 or /std:c++26.
set(CMAKE_C_EXTENSIONS OFF)
set(CMAKE_CXX_EXTENSIONS OFF)

# clang-cl does not implement MSVC /analyze.
# /wd4458 suppresses shadowing warnings from constructors that intentionally
# reuse the name of the member they initialize.
set(_common_warning_options /WX /W4)
if(NOT (CMAKE_CXX_COMPILER_ID STREQUAL "Clang" AND CMAKE_CXX_SIMULATE_ID STREQUAL "MSVC"))
	list(APPEND _common_warning_options /analyze)
endif()
add_compile_options(
	${_common_warning_options}
	$<$<COMPILE_LANGUAGE:C>:/std:clatest>
	$<$<COMPILE_LANGUAGE:CXX>:/std:c++latest>
	$<$<COMPILE_LANGUAGE:CXX>:/Zc:__cplusplus>
	$<$<COMPILE_LANGUAGE:CXX>:/permissive->
	$<$<COMPILE_LANGUAGE:CXX>:/wd4458>
)

message(STATUS "dechamps_cpplog C standard: /std:clatest")
message(STATUS "dechamps_cpplog C++ standard: /std:c++latest")

add_library(log STATIC log.cpp)
target_include_directories(log INTERFACE "$<INSTALL_INTERFACE:include>")

install(FILES log.h DESTINATION include/dechamps_cpplog)
install(TARGETS log EXPORT dechamps_cpplog-config ARCHIVE DESTINATION lib/dechamps_cpplog)
install(EXPORT dechamps_cpplog-config NAMESPACE dechamps_cpplog:: DESTINATION lib/cmake/dechamps_cpplog)
