"""Generate the bell-keeper's dialogue using Piper and ru_RU-denis-medium.onnx (CC0 dataset)."""
import sys,wave
from piper import PiperVoice, SynthesisConfig
voice=PiperVoice.load(sys.argv[1])
for i,words in enumerate(["Слышишь прилив? Теперь он по твою душу.", "Тише. Ты ведь уже знаешь, что будет дальше.", "Даже на коленях ты ещё можешь ползти.", "Сколько раз мне придётся тебя провожать?","Поздно. Море забирает своё."]):
    with wave.open(f'audio/voice{i}.wav','wb') as file:
        voice.synthesize_wav(words, file, syn_config=SynthesisConfig(length_scale=1.09,noise_scale=.4,noise_w_scale=.29))
