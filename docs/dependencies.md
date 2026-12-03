# Project dependencies

## O3DE

| Version | Source                                                     |
| ------- | ---------------------------------------------------------- |
| 26.05   | https://o3debinaries.org/main/Latest/Linux/o3de_2605_0.deb |

`scripts/install_o3de.sh` installs it.

## O3DE gems

| Gem Name                 | Repository URL                                            |
| ------------------------ | --------------------------------------------------------- |
| o3de-extras (2605.0)     | https://github.com/o3de/o3de-extras.git                   |
| o3de-humanworker-gem     | https://github.com/RobotecAI/o3de-humanworker-gem.git     |
| robotec-o3de-tools       | https://github.com/RobotecAI/robotec-o3de-tools.git       |
| robotec-warehouse-assets | https://github.com/RobotecAI/robotec-warehouse-assets.git |
| robotec-generic-assets   | https://github.com/RobotecAI/robotec-generic-assets.git   |

## ROS 2

Most ROS 2 dependencies (MoveIt 2, Nav2, `ros2_control`, `control_msgs`,
`simulation_interfaces`, and the rest) come from the
[RoboStack](https://robostack.github.io) `robostack-jazzy` conda channel and are
installed automatically by pixi — see `[dependencies]` in `pixi.toml`. They are no
longer vcs-imported or built from source.

These packages are built from source (see `ros2_ws.repos`):

| Package Name         | Repository URL                                                 |
| -------------------- | -------------------------------------------------------------- |
| robotnik_common      | https://github.com/RobotnikAutomation/robotnik_common.git      |
| robotnik_description | https://github.com/RobotnikAutomation/robotnik_description.git |
| robotnik_sensors     | https://github.com/RobotnikAutomation/robotnik_sensors.git     |
| rai_interfaces       | https://github.com/RobotecAI/rai_interfaces.git                |

## Python

| Package Name | Repository URL                                            |
| ------------ | --------------------------------------------------------- |
| rai-core     | https://github.com/RobotecAI/rai.git                      |
| rai-whoami   | https://github.com/RobotecAI/rai/tree/main/src/rai_whoami |

## Inference

| Inference Engine | Backend          | Repository URL                            |
| ---------------- | ---------------- | ----------------------------------------- |
| llama.cpp        | GPU (Vulkan)/CPU | https://github.com/ggml-org/llama.cpp.git |
| FastFlowLM       | AMD Ryzen AI NPU | https://github.com/ROCm/FastFlowLM.git    |

## Models

`config.toml` is the single source of truth for which models are served, on which
backend, and from which weights. The endpoints it defines today:

| Model name           | Type      | Backend          | Source                                           |
| -------------------- | --------- | ---------------- | ------------------------------------------------ |
| Qwen3.6-35B-A3B      | LLM       | GPU (llama.cpp)  | https://huggingface.co/Qwen/Qwen3.6-35B-A3B      |
| Qwen3-VL-4B-Instruct | VLM       | GPU (llama.cpp)  | https://huggingface.co/Qwen/Qwen3-VL-4B-Instruct |
| gemma3:4b            | VLM       | NPU (FastFlowLM) | https://huggingface.co/google/gemma-3-4b-it      |
| Qwen3-Embedding-0.6B | Embedding | GPU (llama.cpp)  | https://huggingface.co/Qwen/Qwen3-Embedding-0.6B |
| Qwen3-Reranker-0.6B  | Reranker  | GPU (llama.cpp)  | https://huggingface.co/Qwen/Qwen3-Reranker-0.6B  |

Qwen3.6-35B-A3B is the LLM for the megamind and general agents. Qwen3-VL-4B-Instruct serves the inspection and condition agents and megamind's image description tool; gemma3:4b serves the safety agent on the NPU.
