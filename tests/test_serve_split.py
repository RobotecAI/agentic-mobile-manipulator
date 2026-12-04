# Copyright (C) 2025 Advanced Micro Devices, Inc.
# Developed by Robotec.ai sp. z o.o.
#
# Licensed under the Apache License, Version 2.0 (the "License");
# you may not use this file except in compliance with the License.
# You may obtain a copy of the License at
#
#         http://www.apache.org/licenses/LICENSE-2.0
#
# Unless required by applicable law or agreed to in writing, software
# distributed under the License is distributed on an "AS IS" BASIS,
# WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
# See the License for the specific language governing permissions and
# limitations under the License.

from rai_app.inference.serve import split_parts


def test_split_parts():
    assert split_parts("u/a.gguf?x", "/m/a.gguf") == [("u/a.gguf?x", "/m/a.gguf")]
    assert split_parts("u/a-00001-of-00002.gguf?x", "/m/a-00001-of-00002.gguf") == [
        ("u/a-00001-of-00002.gguf?x", "/m/a-00001-of-00002.gguf"),
        ("u/a-00002-of-00002.gguf?x", "/m/a-00002-of-00002.gguf"),
    ]
