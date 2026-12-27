//
//  InstructionCount.swift
//  SwiftCodeMetricsTests
//
//  How much work some code does: the instructions this process executes for
//  it, on every thread. Time depends on what else the machine is doing:
//  elapsed time counts the wait for a core, and processor time grows when
//  other work competes for the processor. The number of instructions barely
//  moves, so a limit on it fails only when the code does more (issue 19).
//

import Darwin

/// Counts executed instructions.
enum InstructionCount {
    private static let billion = 1e9

    /// Whether the system counts instructions; some virtual machines don't.
    static var isAvailable: Bool {
        executed() > 0
    }

    /// The instructions the process executes while `body` runs, in
    /// billions. Only meaningful when nothing else runs in the process, as
    /// in an exit test.
    static func billions(during body: () -> Void) -> Double {
        let start = executed()
        body()
        return Double(executed() - start) / billion
    }

    /// The instructions the process has executed so far, or 0 when they
    /// aren't counted.
    private static func executed() -> UInt64 {
        var usage = rusage_info_v4()
        let status = withUnsafeMutablePointer(to: &usage) { pointer in
            pointer.withMemoryRebound(to: rusage_info_t?.self, capacity: 1) { buffer in
                proc_pid_rusage(getpid(), RUSAGE_INFO_V4, buffer)
            }
        }
        return status == 0 ? usage.ri_instructions : 0
    }
}
