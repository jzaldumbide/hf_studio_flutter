"""
HF Studio Backend - Ready for 100% FREE Hugging Face CPU Basic Space (2 vCPU, 16GB RAM).
Exposes Gradio REST API endpoints consumed by `hf_studio_flutter`:
  - /gradio_api/call/translate
  - /gradio_api/call/generate
  - /gradio_api/call/summarize
"""

import os
import gradio as gr
import torch
from transformers import AutoModelForCausalLM, AutoTokenizer

MODEL_ID = os.environ.get("HF_STUDIO_MODEL", "Qwen/Qwen2.5-0.5B-Instruct")

tokenizer = AutoTokenizer.from_pretrained(MODEL_ID)
model = AutoModelForCausalLM.from_pretrained(
    MODEL_ID,
    torch_dtype=torch.float32,
    low_cpu_mem_usage=True,
)
model.eval()

LANG_NAMES = {
    "es": "Spanish",
    "en": "English",
    "fr": "French",
    "de": "German",
    "pt": "Portuguese",
    "it": "Italian",
    "ja": "Japanese",
    "zh": "Chinese",
}


def _run_chat(system_prompt: str, user_prompt: str, temperature: float = 0.4, max_new_tokens: int = 384) -> str:
    messages = [
        {"role": "system", "content": system_prompt},
        {"role": "user", "content": user_prompt},
    ]
    prompt = tokenizer.apply_chat_template(
        messages, tokenize=False, add_generation_prompt=True
    )
    inputs = tokenizer(prompt, return_tensors="pt")
    do_sample = temperature > 0.05
    with torch.no_grad():
        output_ids = model.generate(
            **inputs,
            max_new_tokens=max_new_tokens,
            do_sample=do_sample,
            temperature=max(temperature, 0.1) if do_sample else None,
            pad_token_id=tokenizer.eos_token_id,
        )
    generated = output_ids[0][inputs["input_ids"].shape[1]:]
    return tokenizer.decode(generated, skip_special_tokens=True).strip()


def translate(text: str, source_code: str = "es", target_code: str = "en") -> str:
    if not text or not text.strip():
        return ""
    src = LANG_NAMES.get(source_code, source_code)
    tgt = LANG_NAMES.get(target_code, target_code)
    system = (
        f"You are a precise translator. Translate the user text from {src} to {tgt}. "
        "Output ONLY the translation without commentary or quotes."
    )
    return _run_chat(system, text.strip(), temperature=0.1, max_new_tokens=384)


def generate(prompt: str, style: str = "Equilibrado", temperature: float = 0.7) -> str:
    if not prompt or not prompt.strip():
        return ""
    system = (
        f"Eres un asistente útil en español. Adopta un estilo '{style}' "
        "y responde de forma clara y bien estructurada."
    )
    return _run_chat(system, prompt.strip(), temperature=float(temperature), max_new_tokens=420)


def summarize(text: str, summary_format: str = "Puntos clave") -> str:
    if not text or not text.strip():
        return ""
    system = (
        f"Eres un experto en síntesis de textos en español. Resume el siguiente texto "
        f"en formato '{summary_format}'. Devuelve únicamente el resumen."
    )
    return _run_chat(system, text.strip(), temperature=0.25, max_new_tokens=320)


with gr.Blocks(title="HF Studio Free Backend") as demo:
    gr.Markdown(
        f"# HF Studio Backend (Gratis en CPU)\nModelo activo: **`{MODEL_ID}`**"
    )

    with gr.Tab("Traducir"):
        t_in = gr.Textbox(label="Texto", lines=4)
        with gr.Row():
            t_src = gr.Dropdown(list(LANG_NAMES.keys()), value="es", label="Origen")
            t_dst = gr.Dropdown(list(LANG_NAMES.keys()), value="en", label="Destino")
        t_btn = gr.Button("Traducir")
        t_out = gr.Textbox(label="Traducción", lines=4)
        t_btn.click(translate, inputs=[t_in, t_src, t_dst], outputs=t_out, api_name="translate")

    with gr.Tab("Generar"):
        g_in = gr.Textbox(label="Prompt", lines=4)
        with gr.Row():
            g_style = gr.Textbox(value="Equilibrado", label="Estilo")
            g_temp = gr.Slider(0.0, 1.2, value=0.7, step=0.1, label="Temperature")
        g_btn = gr.Button("Generar")
        g_out = gr.Textbox(label="Resultado", lines=6)
        g_btn.click(generate, inputs=[g_in, g_style, g_temp], outputs=g_out, api_name="generate")

    with gr.Tab("Resumir"):
        s_in = gr.Textbox(label="Texto largo", lines=6)
        s_fmt = gr.Textbox(value="Puntos clave", label="Formato")
        s_btn = gr.Button("Resumir")
        s_out = gr.Textbox(label="Resumen", lines=5)
        s_btn.click(summarize, inputs=[s_in, s_fmt], outputs=s_out, api_name="summarize")

if __name__ == "__main__":
    demo.queue().launch()
