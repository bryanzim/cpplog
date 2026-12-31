#pragma once

#include <algorithm>
#include <condition_variable>
#include <cstdint>
#include <filesystem>
#include <fstream>
#include <functional>
#include <limits>
#include <mutex>
#include <optional>
#include <sstream>
#include <string>
#include <string_view>
#include <thread>
#include <utility>
#include <vector>

namespace dechamps_cpplog
{

    class LogSink
    {
    public:
        virtual ~LogSink() noexcept = default;

        virtual void Write(std::string_view str) = 0;
    };

    class PreambleLogSink final : public LogSink
    {
    public:
        explicit PreambleLogSink(LogSink& backend);

        void Write(const std::string_view str) override { backend.Write(str); }

    private:
        LogSink& backend;
    };

    class StreamLogSink final : public LogSink
    {
    public:
        explicit StreamLogSink(std::ostream& stream) : stream(stream) {}

        void Write(const std::string_view str) override { stream << str << std::endl; }

    private:
        std::ostream& stream;
    };

    class FileLogSink final : public LogSink
    {
    public:
        struct Options final
        {
            std::uintmax_t maxSizeBytes{ 1U * 1024U * 1024U * 1024U };
            std::uintmax_t sizeCheckPeriodBytes{ std::max<std::uintmax_t>(maxSizeBytes / 10U, 1U) };
        };

        explicit FileLogSink(std::filesystem::path path) : FileLogSink(std::move(path), Options{}) {}
        FileLogSink(std::filesystem::path path, Options options);
        ~FileLogSink() override;

        void Write(const std::string_view str) override;

    private:
        void CheckSize();

        const std::filesystem::path path;
        Options options;
        std::ofstream stream;
        StreamLogSink stream_sink{ stream };
        std::uintmax_t bytesRemainingUntilSizeCheck{ (std::numeric_limits<std::uintmax_t>::max)() };
    };

    class ThreadSafeLogSink final : public LogSink
    {
    public:
        explicit ThreadSafeLogSink(LogSink& backend) : backend(backend) {}

        void Write(const std::string_view str) override;

    private:
        std::mutex mutex;
        LogSink& backend;
    };

    class AsyncLogSink final : public LogSink
    {
    public:
        explicit AsyncLogSink(LogSink& backend);
        ~AsyncLogSink() override;

        void Write(const std::string_view str) override;

    private:
        void RunThread();

        LogSink& backend;
        std::mutex mutex;
        std::condition_variable stateChanged;
        std::vector<std::string> queue;
        bool shutdown{ false };

        std::thread thread;
    };

    class Logger final
    {
    public:
        struct Options final
        {
            bool prependTime{ true };
            bool prependProcessId{ true };
            bool prependThreadId{ true };
        };

        explicit Logger(LogSink* sink) : Logger(sink, Options{}) {}
        explicit Logger(LogSink* sink, const Options& options);
        ~Logger();

        template <typename T>
        friend Logger&& operator<<(Logger&& lhs, T&& rhs)
        {
            if (lhs.enabledState.has_value())
            {
                lhs.enabledState->stream << std::forward<T>(rhs);
            }
            return std::move(lhs);
        }

    private:
        struct EnabledState
        {
            explicit EnabledState(LogSink& sink) : sink(sink) {}

            LogSink& sink;
            std::stringstream stream;
        };

        std::optional<EnabledState> enabledState;
    };

}
