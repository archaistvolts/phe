const std = @import("std");
const ev = @import("src/root.zig");
const BenchTarget = enum {
    /// HenryRLee/PokerHandEvaluator
    phe_c,
    /// archaistvolts/poker_eval
    eval,
    /// archaistvolts/poker_eval including parsing
    @"eval-parse",
};

pub fn build(b: *std.Build) !void {
    const target = b.standardTargetOptions(.{});
    const optimize = b.standardOptimizeOption(.{});
    const options = b.addOptions();
    const options_mod = options.createModule();
    options.addOption(bool, "trace", b.option(bool, "trace", "show debug trace output. default false.") orelse false);
    const bench_target = b.option(BenchTarget, "bench-target", "which target to bench.  default ev_z.") orelse .eval;
    options.addOption(BenchTarget, "bench_target", bench_target);
    options.addOption(ev.Variant, "bench_variant", b.option(ev.Variant, "bench-variant", "default high7.") orelse .high7);
    options.addOption(bool, "verbose", b.option(bool, "verbose", "print bench timings to stderr. default false.") orelse false);
    const strip = b.option(bool, "strip", "strip debug symbols");

    const root_mod = b.addModule("poker_eval", .{
        .root_source_file = b.path("src/root.zig"),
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

    const tests = b.addTest(.{
        .root_module = b.createModule(.{
            .root_source_file = b.path("src/root.zig"),
            .target = target,
            .optimize = optimize,
            .imports = &.{.{ .name = "build-options", .module = options_mod }},
        }),
    });
    tests.filters = if (b.option([]const u8, "test-filter", "test filter")) |f| b.dupeStrings(&.{f}) else &.{};
    const teststep = b.step("test", "Run and install library tests");
    const testsrun = b.addRunArtifact(tests);
    testsrun.has_side_effects = true;
    teststep.dependOn(&testsrun.step);
    teststep.dependOn(&b.addInstallArtifact(tests, .{}).step);

    const bench = b.addExecutable(.{
        .name = "bench",
        .root_module = b.createModule(.{
            .root_source_file = b.path("src/bench.zig"),
            .target = target,
            .optimize = optimize,
            .imports = &.{
                .{ .name = "poker_eval", .module = root_mod },
                .{ .name = "build-options", .module = options_mod },
            },
            .strip = strip,
        }),
    });
    bench.root_module.linkLibrary(phe_lib);
    const benchstep = b.step("bench", "Install benchmark");
    benchstep.dependOn(&b.addInstallArtifact(bench, .{}).step);

    const eval_exe = b.addExecutable(.{
        .name = "poker-eval",
        .root_module = b.createModule(.{
            .root_source_file = b.path("src/main.zig"),
            .target = target,
            .optimize = optimize,
            .imports = &.{.{ .name = "poker_eval", .module = root_mod }},
        }),
    });
    const evalstep = b.step("eval", "Install eval");
    evalstep.dependOn(&b.addInstallArtifact(eval_exe, .{}).step);

    const c_lib = b.addLibrary(.{
        .name = "pokerev",
        .linkage = .dynamic,
        .root_module = b.createModule(.{
            .target = target,
            .optimize = optimize,
            .root_source_file = b.path("src/c_api.zig"),
            .imports = &.{.{ .name = "poker_eval", .module = root_mod }},
        }),
    });
    const c_libstep = b.step("c-lib", "Install shared libpokerev");
    c_libstep.dependOn(&b.addInstallArtifact(c_lib, .{}).step);

    const c_lib_test = b.addExecutable(.{
        .name = "pokerev_test",
        .root_module = b.createModule(.{ .target = target, .optimize = optimize }),
    });
    c_lib_test.root_module.addCSourceFile(.{ .file = b.path("src/c_api_tests.c") });
    c_lib_test.root_module.link_libc = true;
    c_lib_test.root_module.linkLibrary(c_lib);
    const c_lib_teststep = b.step("c-lib-test", "Run c lib tests");
    c_lib_teststep.dependOn(&b.addRunArtifact(c_lib_test).step);

    const exe_check = b.addExecutable(.{ .name = "check", .root_module = root_mod });
    const check = b.step("check", "Check everything compiles");
    check.dependOn(&exe_check.step);
    check.dependOn(&tests.step);
    check.dependOn(&bench.step);
    check.dependOn(&eval_exe.step);
    check.dependOn(&c_lib.step);

    const lib = b.addLibrary(.{ .root_module = root_mod, .name = "poker_eval" });
    const docs = b.addInstallDirectory(.{
        .source_dir = lib.getEmittedDocs(),
        .install_dir = .{ .prefix = {} },
        .install_subdir = "docs",
    });
    const docs_step = b.step("docs", "Generate documentation to zig-out/docs.");
    docs_step.dependOn(&docs.step);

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
