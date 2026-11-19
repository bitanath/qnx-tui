pub const debug = false;
pub const hostModel = true;
pub const modelFile = "";
pub const prefillBatch: usize = 64;
pub const decisionBatch: usize = 64;
pub const wasmKernels = true;
pub const wasmDot = "asm";
// Build-time inference policy: thinking off for both models, 4096-token context.
pub const think = false;
pub const contextSize: usize = 4096;
