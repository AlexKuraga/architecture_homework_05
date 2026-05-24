cmake_minimum_required(VERSION 3.16)

project(poco_file_storage_api LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_CXX_EXTENSIONS OFF)

find_package(Poco REQUIRED
    Foundation
    Util
    Net
    JSON
    Data
)

find_package(PostgreSQL REQUIRED)

add_executable(file_storage_api
    src/main.cpp
    src/RedisCache.cpp
)

target_include_directories(file_storage_api PRIVATE
    ${PostgreSQL_INCLUDE_DIRS}

    /usr/local/include
)

target_link_directories(file_storage_api PRIVATE
    /usr/local/lib
)

target_link_libraries(file_storage_api PRIVATE
    Poco::Foundation
    Poco::Util
    Poco::Net
    Poco::JSON
    Poco::Data

    ${PostgreSQL_LIBRARIES}

    PocoDataPostgreSQL

    redis++
    hiredis
)

target_compile_options(file_storage_api PRIVATE
    -Wpedantic
)