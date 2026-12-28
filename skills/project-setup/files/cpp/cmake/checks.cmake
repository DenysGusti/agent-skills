# Warnings and sanitizers for the targets of the project. In CMakeLists.txt after project(), before the targets, and
# after libraries that are built along (their code is not ours to fix):
#     include(cmake/checks.cmake)

set(PROJECT_SANITIZER "" CACHE STRING "test builds: address (MSVC), address,undefined or thread (g++); empty: none")

# compile_commands.json for clang-tidy, which does not know the warnings and the module options of g++
option(PROJECT_LINT "configure for clang-tidy (preset linux-lint)" OFF)
if (PROJECT_LINT)
    set(CMAKE_EXPORT_COMPILE_COMMANDS ON)
    set(CMAKE_CXX_SCAN_FOR_MODULES OFF)
    return()
endif ()

# Every warning, less those that say nothing about the code, each with its reason; one is left out here for the whole
# project, never in a single place. A warning stops the build. Not with a sanitizer: the code it adds makes g++ report
# errors that are none (GCC manual, Instrumentation Options); the same sources are built without one.
if (NOT PROJECT_SANITIZER)
    set(CMAKE_COMPILE_WARNING_AS_ERROR ON)
endif ()

if (MSVC)
    add_compile_options(/utf-8 /permissive- /Wall
            /external:anglebrackets /external:W0        # headers included with <> are not ours
            /wd4514 /wd4710 /wd4711                     # what the optimiser inlined or left out
            /wd4820 /wd4371                             # padding and layout of a struct
            /wd4623 /wd4625 /wd4626 /wd5026 /wd5027     # a const or reference member: no copy or move, as intended
            /wd5045                                     # where /Qspectre would add code
            /wd4866 /wd4868)                            # the order in which the values of a {} list are computed
elseif (CMAKE_CXX_COMPILER_ID STREQUAL "GNU")
    # left out: -Wswitch-enum and -Wswitch-default (each wants what the other forbids; -Wswitch of -Wall reports a value
    # handled nowhere)
    add_compile_options(-Wall -Wextra -Wpedantic -Wconversion -Wsign-conversion -Warith-conversion -Wshadow
            -Wold-style-cast -Wuseless-cast -Wcast-qual -Wcast-align=strict -Wduplicated-cond -Wduplicated-branches
            -Wlogical-op -Wnull-dereference -Wdouble-promotion -Wfloat-equal -Wformat=2 -Wnon-virtual-dtor
            -Woverloaded-virtual -Wredundant-decls -Wextra-semi -Wsuggest-override -Wimplicit-fallthrough=5
            -Wdeprecated-copy-dtor -Wredundant-tags -Wmismatched-tags)
else ()
    message(FATAL_ERROR "no list of warnings for ${CMAKE_CXX_COMPILER_ID} yet: add one here")
endif ()

if (PROJECT_SANITIZER)
    if (MSVC)
        add_compile_options(/fsanitize=${PROJECT_SANITIZER} /Zi)
        add_link_options(/INCREMENTAL:NO)
    else ()
        # -fno-sanitize-recover: undefined behaviour is otherwise only printed, the program ends with 0 and the test
        # passes
        add_compile_options(-fsanitize=${PROJECT_SANITIZER} -fno-sanitize-recover=all -fno-omit-frame-pointer -g)
        add_link_options(-fsanitize=${PROJECT_SANITIZER})
    endif ()
endif ()
