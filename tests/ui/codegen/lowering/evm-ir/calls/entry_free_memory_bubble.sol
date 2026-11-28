//@ revisions: ir run
//@[ir] compile-flags: -Ogas -Zdump=evm-ir-runtime
//@[ir] filecheck:
//@[run] compile-flags: -Ogas
//@ run-call-fail: Bubble::outer() => 0x7924ea7c000000000000000000000000000000000000000000000000000000000000000100000000000000000000000000000000000000000000000000000000000000020000000000000000000000000000000000000000000000000000000000000003

// A failed call reverts with `returndatacopy(0, 0, returndatasize())` and
// `revert(0, returndatasize())`, which reads only the copied bytes, so it does not observe the
// free memory pointer and the entry skips its initialization. The 100-byte revert data covers
// the pointer's slot and comes back unchanged.
// CHECK-LABEL: @module Bubble_runtime
// CHECK: push 0x87c3dbb6
// CHECK-NOT: push 64
// CHECK: staticcall
contract Bubble {
    error E(uint256 a, uint256 b, uint256 c);

    function outer() external view {
        this.inner();
    }

    function inner() external pure {
        revert E(1, 2, 3);
    }
}

// The revert reads the slot past the copied returndata, so the entry keeps the initialization.
// CHECK-LABEL: @module Exposed_runtime
// CHECK: function outer() external
// CHECK-NEXT: push 128
// CHECK-NEXT: push 64
// CHECK-NEXT: mstore
contract Exposed {
    function outer() external {
        (bool ok,) = address(this).call("");
        assembly {
            if iszero(ok) {
                returndatacopy(0, 0, returndatasize())
                revert(0, 0x60)
            }
        }
    }

    fallback() external {
        revert();
    }
}
