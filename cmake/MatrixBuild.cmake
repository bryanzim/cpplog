# Configures and builds the four Release variants:
#   MSVC  x86, MSVC  x64, ClangCL x86, ClangCL x64
# The inner project is this same source tree with CPPLOG_BUILD_ALL left OFF.

find_program(CPPLOG_VSWHERE vswhere
	PATHS
		"$ENV{ProgramFiles\(x86\)}/Microsoft Visual Studio/Installer"
		"$ENV{ProgramFiles}/Microsoft Visual Studio/Installer")
if(NOT CPPLOG_VSWHERE)
	message(FATAL_ERROR "vswhere.exe was not found. Install Visual Studio with the MSVC x86/x64 toolset.")
endif()

execute_process(
	COMMAND "${CPPLOG_VSWHERE}" -latest -products * -requires Microsoft.VisualStudio.Component.VC.Tools.x86.x64
			-property installationVersion
	OUTPUT_VARIABLE CPPLOG_VS_VERSION
	OUTPUT_STRIP_TRAILING_WHITESPACE
	RESULT_VARIABLE CPPLOG_VS_RESULT)
if(NOT CPPLOG_VS_RESULT EQUAL 0 OR CPPLOG_VS_VERSION STREQUAL "")
	message(FATAL_ERROR "Visual Studio with the MSVC x86 and x64 toolsets was not found.")
endif()
string(REGEX MATCH "^[0-9]+" CPPLOG_VS_MAJOR "${CPPLOG_VS_VERSION}")

execute_process(COMMAND "${CMAKE_COMMAND}" --help OUTPUT_VARIABLE CPPLOG_CMAKE_HELP)
string(REGEX MATCH "Visual Studio ${CPPLOG_VS_MAJOR} [0-9]+" CPPLOG_VS_GENERATOR "${CPPLOG_CMAKE_HELP}")
if(NOT CPPLOG_VS_GENERATOR)
	message(FATAL_ERROR
		"CMake has no Visual Studio ${CPPLOG_VS_MAJOR} generator. "
		"Install a CMake build that knows this Visual Studio version.")
endif()

execute_process(
	COMMAND "${CPPLOG_VSWHERE}" -latest -products * -requires Microsoft.VisualStudio.Component.VC.Llvm.Clang
			-property installationPath
	OUTPUT_VARIABLE CPPLOG_CLANG_VS
	OUTPUT_STRIP_TRAILING_WHITESPACE)
if(CPPLOG_CLANG_VS STREQUAL "")
	message(FATAL_ERROR
		"The Visual Studio C++ Clang tools are not installed. "
		"Install the \"C++ Clang tools for Windows\" component (toolset ClangCL).")
endif()

message(STATUS "cpplog matrix generator: ${CPPLOG_VS_GENERATOR}")

if(POLICY CMP0225)
	cmake_policy(SET CMP0225 NEW)
endif()
include(ExternalProject)

function(cpplog_add_variant target_name compiler_tag platform toolset)
	set(generator_args
		SOURCE_DIR "${CMAKE_SOURCE_DIR}"
		BINARY_DIR "${CMAKE_BINARY_DIR}/${target_name}"
		CMAKE_GENERATOR "${CPPLOG_VS_GENERATOR}"
		CMAKE_GENERATOR_PLATFORM "${platform}")
	if(NOT toolset STREQUAL "")
		list(APPEND generator_args CMAKE_GENERATOR_TOOLSET "${toolset}")
	endif()

	if(platform STREQUAL "Win32")
		set(arch_name "x86")
	else()
		set(arch_name "x64")
	endif()
	set(install_prefix "${CMAKE_BINARY_DIR}/install/${compiler_tag}/${arch_name}")
	file(TO_CMAKE_PATH "${install_prefix}" install_prefix)

	ExternalProject_Add(${target_name}
		${generator_args}
		CMAKE_ARGS
			-DCPPLOG_BUILD_ALL=OFF
			-DCMAKE_INSTALL_PREFIX=${install_prefix}
		BUILD_COMMAND "${CMAKE_COMMAND}" --build <BINARY_DIR> --config Release
		INSTALL_COMMAND "${CMAKE_COMMAND}" --install <BINARY_DIR> --config Release
		BUILD_ALWAYS TRUE
		USES_TERMINAL_CONFIGURE TRUE
		USES_TERMINAL_BUILD TRUE)
endfunction()

cpplog_add_variant(cpplog-msvc-x86  msvc  Win32 "")
cpplog_add_variant(cpplog-msvc-x64  msvc  x64   "")
cpplog_add_variant(cpplog-clang-x86 clang Win32 ClangCL)
cpplog_add_variant(cpplog-clang-x64 clang x64   ClangCL)

add_custom_target(cpplog-all
	DEPENDS cpplog-msvc-x86 cpplog-msvc-x64 cpplog-clang-x86 cpplog-clang-x64)
