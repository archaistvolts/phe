const std = @import("std");
const ev = @import("src/evaluator.zig");
const BenchTarget = enum {
    /// HenryRLee/PokerHandEvaluator
    phe_c,
    /// archaistvolts/phe original
    phe_z,
    /// archaistvolts/poker_eval
    poker_eval,
};

pub fn build(b: *std.Build) !void {
    const target = b.standardTargetOptions(.{});
    const optimize = b.standardOptimizeOption(.{});
    const options = b.addOptions();
    const options_mod = options.createModule();
    options.addOption(bool, "trace", b.option(bool, "trace", "show debug trace output. default false.") orelse false);
    const bench_target = b.option(BenchTarget, "bench-target", "which target to bench.  default ev_z.") orelse .poker_eval;
    options.addOption(BenchTarget, "bench_target", bench_target);
    options.addOption(ev.Variant, "benchV", b.option(ev.Variant, "benchV", "default .high7.") orelse .high7);
    options.addOption(bool, "verbose", b.option(bool, "verbose", "print bench timings to stderr. default false.") orelse false);
    options.addOption(bool, "run_slow_tests", b.option(bool, "run-slow-tests", "run slow tests. default false.") orelse false);
    const strip = b.option(bool, "strip", "strip debug symbols");

    const root_mod = b.addModule("poker_eval", .{
        .root_source_file = b.path("src/evaluator.zig"),
        .target = target,
        .optimize = optimize,
        .imports = &.{.{ .name = "build-options", .module = options_mod }},
        .strip = strip,
    });

    const phe_dep = b.dependency("PokerHandEvaluator", .{ .target = target, .optimize = optimize });
    const phe_lib = b.addLibrary(.{
        .name = "phe",
        .root_module = b.createModule(.{ .target = target, .optimize = optimize }),
    });
    phe_lib.root_module.link_libc = true;
    phe_lib.root_module.addCSourceFile(.{ .file = phe_dep.path("cpp/src/evaluator5.c") });
    phe_lib.root_module.addCSourceFile(.{ .file = phe_dep.path("cpp/src/evaluator6.c") });
    phe_lib.root_module.addCSourceFile(.{ .file = phe_dep.path("cpp/src/evaluator7.c") });
    phe_lib.root_module.addCSourceFile(.{ .file = phe_dep.path("cpp/src/evaluator_plo4.c") });
    phe_lib.root_module.addCSourceFile(.{ .file = phe_dep.path("cpp/src/hash.c") });
    phe_lib.root_module.addCSourceFile(.{ .file = phe_dep.path("cpp/src/tables_bitwise.c") });
    phe_lib.root_module.addCSourceFile(.{ .file = phe_dep.path("cpp/src/hashtable.c") });
    phe_lib.root_module.addCSourceFile(.{ .file = phe_dep.path("cpp/src/dptables.c") });
    phe_lib.root_module.addCSourceFile(.{ .file = phe_dep.path("cpp/src/hashtable5.c") });
    phe_lib.root_module.addCSourceFile(.{ .file = phe_dep.path("cpp/src/hashtable6.c") });
    phe_lib.root_module.addCSourceFile(.{ .file = phe_dep.path("cpp/src/hashtable7.c") });
    phe_lib.root_module.addCSourceFile(.{ .file = phe_dep.path("cpp/src/tables_plo4.c") });
    phe_lib.root_module.addIncludePath(phe_dep.path("cpp/src"));

    const phe_zig_dep = b.dependency("phe_zig", .{ .target = target, .optimize = optimize });

    var tests = b.addTest(.{
        .root_module = b.createModule(.{
            .root_source_file = b.path("src/evaluator.zig"),
            .target = target,
            .optimize = optimize,
            .imports = &.{
                .{ .name = "phe", .module = phe_zig_dep.module("phe") },
                .{ .name = "build-options", .module = options_mod },
            },
        }),
    });
    tests.filters = if (b.option([]const u8, "test-filter", "test filter")) |f| b.dupeStrings(&.{f}) else &.{};
    const teststep = b.step("test", "Run library tests");
    const testsrun = b.addRunArtifact(tests);
    testsrun.has_side_effects = true;
    teststep.dependOn(&testsrun.step);

    b.installArtifact(tests);

    const bench = b.addExecutable(.{
        .name = "bench",
        .root_module = b.createModule(.{
            .root_source_file = b.path("src/bench.zig"),
            .target = target,
            .optimize = optimize,
            .imports = &.{
                .{ .name = "poker_eval", .module = root_mod },
                .{ .name = "phe", .module = phe_zig_dep.module("phe") },
                .{ .name = "build-options", .module = options_mod },
            },
            .strip = strip,
        }),
    });
    bench.root_module.linkLibrary(phe_lib);
    const benchstep = b.step("bench", "Run a benchmark");
    const benchrun = b.addRunArtifact(bench);
    benchrun.has_side_effects = true;
    benchstep.dependOn(&benchrun.step);
    b.installArtifact(bench);

    const exe_check = b.addExecutable(.{ .name = "check", .root_module = root_mod });
    const check = b.step("check", "Check if everything compiles");
    check.dependOn(&exe_check.step);
    check.dependOn(&tests.step);
    check.dependOn(&bench.step);

    const eval_exe = b.addExecutable(.{
        .name = "poker-eval",
        .root_module = b.createModule(.{
            .root_source_file = b.path("src/main.zig"),
            .target = target,
            .optimize = optimize,
            .imports = &.{.{ .name = "poker_eval", .module = root_mod }},
        }),
    });
    b.installArtifact(eval_exe);
    const run_eval = b.step("run", "Run eval");
    run_eval.dependOn(&eval_exe.step);

    // const wasm_lib = b.addExecutable(.{
    //     .name = "poker-evaluator",
    //     .root_module = b.createModule(.{
    //         .root_source_file = b.path("src/export.zig"),
    //         .target = b.resolveTargetQuery(try .parse(.{ .arch_os_abi = "wasm32-freestanding" })),
    //         .optimize = optimize,
    //     }),
    // });
    // wasm_lib.import_symbols = true;
    // wasm_lib.entry = .disabled;
    // wasm_lib.rdynamic = true;
    // b.installArtifact(wasm_lib);
}
