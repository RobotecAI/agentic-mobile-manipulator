# Setup

This repository is compatible with the following system:

- System: Ubuntu 24.04
- ROS 2: Jazzy, provided by pixi via RoboStack (no separate ROS 2 install needed)
- Python: 3.12

## Building the Project

### Prerequisites

#### Clone the Repository

```shell
git clone https://github.com/RobotecAI/agentic-mobile-manipulator.git
cd agentic-mobile-manipulator
```

#### Install System Dependencies

Only these come from `apt`; pixi provides the compilers, CMake and the libraries O3DE needs:

```bash
sudo apt update
sudo apt install git git-lfs mesa-vulkan-drivers tmux
```

#### NPU prerequisites (`single-pc-gpu-and-npu` only)

FastFlowLM builds against XRT from the lemonade PPA and needs NPU firmware 1.1 or newer:

```bash
sudo add-apt-repository ppa:lemonade-team/stable
sudo apt update
sudo apt install libxrt-dev libxrt-npu2 libavformat-dev libavutil-dev libavcodec-dev \
    libswresample-dev libswscale-dev libfftw3-dev uuid-dev libdrm-dev
# The NPU device belongs to the render group, and FastFlowLM pins memory.
sudo usermod -aG render $USER
echo "$USER - memlock unlimited" | sudo tee /etc/security/limits.d/99-npu-memlock.conf
```

Both take effect in new login sessions only: log out and back in (or open a new SSH session).

Check the NPU firmware version with `cat /sys/bus/pci/drivers/amdxdna/*/fw_version`. If it is older than 1.1, update it as described in [FastFlowLM on Linux](https://lemonade-server.ai/flm_npu_linux.html).

After `setup`, `inference/FastFlowLM/src/build/flm validate` must report no errors.

#### Install pixi

[pixi](https://pixi.sh) orchestrates all build steps and sets environment variables automatically.

```shell
curl -fsSL https://pixi.sh/install.sh | sh
```

Restart your shell or run `source ~/.bashrc` after installation.

---

### Build Everything

```shell
pixi run -e single-pc-gpu-and-npu setup
```

This single command runs the full build pipeline in the correct order:

| Step | pixi task          | What it does                                                   |
| ---- | ------------------ | -------------------------------------------------------------- |
| 1    | `clone`            | `vcs import` + `git lfs pull` for gems and ROS 2 ws            |
| 2    | `install-o3de`     | Unpack the O3DE SDK to `~/.local/share/o3de` (no sudo)         |
| 3    | `fetch-gems`       | Clone o3de-extras locally, validate all gem paths              |
| 4    | `build-ros2`       | `colcon build` (deps provided by RoboStack)                    |
| 5    | `build-sim`        | CMake configure + Ninja build (GameLauncher)                   |
| 6    | `sync`             | `uv sync` installs the Python dependencies                     |
| 7    | `build-llama`      | Build llama.cpp with the Vulkan backend (GPU)                  |
| 8    | `build-fastflowlm` | Build FastFlowLM for the AMD Ryzen AI NPU backend              |
| 9    | `setup`            | List the built runnables (GameLauncher, llama.cpp, FastFlowLM) |

> Prefer a GPU-only machine (no AMD Ryzen AI NPU)? Use `pixi run -e single-pc-gpu setup`
> instead — it skips step 8. You must also replace `config.toml` with the GPU-only config
> (`cp gpu_config.toml config.toml`); otherwise inference routes the safety VLM to the NPU.
> The agents always read `config.toml`, so copying it is required, not just pointing
> `INFERENCE_CONFIG` at `gpu_config.toml`.

#### Local Inference

Setup already checks out the inference submodules and builds both backends —
llama.cpp (Vulkan, GPU) and FastFlowLM (NPU) — as part of the pipeline above. To
serve models locally you still need to download the weights:

```shell
pixi run -e single-pc-gpu-and-npu download-models # downloads every weight referenced in config.toml (ggufs in parallel, NPU tags via `flm pull`); or grab them manually below
```

`config.toml` is the single source of truth for inference: each `[endpoints.*]`
table fixes a model's backend, port, and weights, and the agents reference those
endpoints by name. `pixi run inference` launches them all. See
[Running the demo](running.md#local-inference).

##### NPU backend (AMD Ryzen™ AI)

The `single-pc-gpu-and-npu` setup above builds FastFlowLM (step 8), so NPU
endpoints are served without extra configuration. [ROCm/FastFlowLM](https://github.com/ROCm/FastFlowLM)
(pinned as a submodule) supports `response_format` JSON schemas, so the agents get
structured output on the NPU through LangChain's `with_structured_output`. Which
endpoints run on the NPU is driven by `backend = "npu"` entries in `config.toml`
— the NPU VLM endpoint serves a FastFlowLM vision tag (default `gemma3:4b`); see
`[endpoints.vlm_safety]`.

Building FastFlowLM only needs the XRT/amdxdna dev headers, but **serving** on
the NPU requires an AMD Ryzen AI processor with the `amdxdna` driver loaded. On an
AMD machine without the NPU, use the GPU-only `single-pc-gpu` setup and copy
`gpu_config.toml` over `config.toml`, so every endpoint runs on llama.cpp. Changing
only `backend` is not enough: the NPU entry has no GGUF weights to load.

---

### Download Models

For every GGUF-backed model in `config.toml`, download the file and place it in `$DEMO_ROOT/models/`:

- Qwen4-35B-A3B: [part 1](https://huggingface.co/unsloth/Qwen4-35B-A3B-GGUF/resolve/main/UD-Q4_K_M/Qwen4-35B-A3B-UD-Q4_K_M-00001-of-00002.gguf?download=true) + [part 2](https://huggingface.co/unsloth/Qwen4-35B-A3B-GGUF/resolve/main/UD-Q4_K_M/Qwen4-35B-A3B-UD-Q4_K_M-00002-of-00002.gguf?download=true) (keep both in the same directory)
- [Qwen3-VL-4B-Instruct](https://huggingface.co/Qwen/Qwen3-VL-4B-Instruct-GGUF/resolve/main/Qwen3VL-4B-Instruct-Q8_0.gguf?download=true) + [mmproj](https://huggingface.co/Qwen/Qwen3-VL-4B-Instruct-GGUF/resolve/main/mmproj-Qwen3VL-4B-Instruct-Q8_0.gguf?download=true)
- [Qwen3-Embedding-0.6B](https://huggingface.co/Qwen/Qwen3-Embedding-0.6B-GGUF/resolve/main/Qwen3-Embedding-0.6B-Q8_0.gguf?download=true)
- [Qwen3-Reranker-0.6B](https://huggingface.co/ggml-org/Qwen3-Reranker-0.6B-Q8_0-GGUF/resolve/main/qwen3-reranker-0.6b-q8_0.gguf?download=true)

The NPU `vlm_safety` model (`gemma3:4b`) has no GGUF; `flm pull` downloads it for you.

---

### Using cloud models instead (low-VRAM machines)

If the machine cannot serve the chat/vision models locally, switch the agents to
OpenAI-hosted models via `cloud_config.toml`:

```shell
cp cloud_config.toml config.toml
export OPENAI_API_KEY=sk-...
```

Your OpenAI account must have access to the models it names (`gpt-5-mini`,
`gpt-5-nano`) — edit the `[endpoints.*]` `model` fields to use different ones.

Everything reads `config.toml`, so the usual commands work unchanged:
`download-models` now fetches only the two RAG GGUFs (embedding + reranker, the
only endpoints still served locally) and `pixi run inference` launches just
those two llama.cpp servers, skipping the remote `backend = "openai"` endpoints.
The NPU is not used in this configuration, so the GPU-only `single-pc-gpu`
environment suffices.

---

## Verify your installation

Once the build is done and the weights are downloaded, run one command to exercise
the whole stack end to end:

```shell
pixi run -e single-pc-gpu-and-npu demo-trace
```

This brings up the full demo (sim, stack, inference, agents, HMI), populates the
scene, sends one task to the orchestrator (ship one CPU), waits for it to finish,
saves the agent trace, and shuts everything down. A successful run ends with:

```
  ● Task complete (marker).

=== Trace saved ===
  runs/<timestamp>
    log.txt         human-readable conversation (orchestrator + subagents)
    trace.jsonl     one JSON record per event
    agents_pane.log raw agents tmux output
    manifest.txt    task + timestamps
```

Open `runs/<timestamp>/log.txt` to read the orchestrator and subagent conversation
for the task.

Environment knobs:

- `TASK`: the task string sent to the orchestrator (default: ship one CPU)
- `MAX_WAIT`: hard cap in seconds on task execution (default: 900)
- `IDLE`: treat this many seconds of trace inactivity as done (default: 180)
- `SKIP_SCENE=1`: skip scene population
- `TRACE_DIR`: output directory (default: `runs/<timestamp>`)

On a GPU-only box, use `-e single-pc-gpu` and copy `gpu_config.toml` over
`config.toml` first (see above).

The conversation trace is written on any agent run (default-on, to `runs/<timestamp>/`);
`demo-trace` just automates a single task plus teardown. Set `AMM_TRACE=0` to
disable it.

### Richer traces with Langfuse (optional)

The orchestrator is already instrumented with a Langfuse callback. Point it at a
Langfuse instance (self-hosted or cloud) to get a full browsable trace, including
nested subagent spans and token usage, alongside the local `runs/` files:

```shell
export LANGFUSE_PUBLIC_KEY=pk-...
export LANGFUSE_SECRET_KEY=sk-...
export LANGFUSE_HOST=http://localhost:3000   # your Langfuse server
```

Without these keys the callback stays inactive and only the local `runs/` trace is
written.

---

## Developer Setup

### Conventional Commits

We use conventional commits to ensure that the commit messages are consistent and follow a specific format. Read more about conventional commits [here](https://www.conventionalcommits.org/en/v1.0.0/).

### Pre-commit

```bash
pixi run -e dev pre-commit-install
```

To run hooks manually:

```bash
pixi run -e dev lint
```

# Next Steps

- [Running the demo](./running.md)
