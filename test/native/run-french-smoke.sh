#!/bin/sh
set -eu

if [ "$#" -ne 2 ]; then
    printf 'Usage: sh test/native/run-french-smoke.sh /path/to/whisper_smoke /path/to/model.bin\n' >&2
    exit 2
fi

speech_test_dir=$(mktemp -d /tmp/cleanvoice-french-smoke.XXXXXX)
printf 'Synthetic test audio: %s\n' "$speech_test_dir"
speech_status=0

say -v Thomas -r 170 -o "$speech_test_dir/short.wav" \
    --file-format WAVE --data-format LEI16@16000 'Bonjour.'
"$1" "$2" "$speech_test_dir/short.wav" 'Bonjour.' || speech_status=1

say -v Thomas -r 155 -o "$speech_test_dir/negative.wav" \
    --file-format WAVE --data-format LEI16@16000 \
    "Je ne veux pas annuler le rendez-vous. Je veux simplement changer l'heure."
"$1" "$2" "$speech_test_dir/negative.wav" \
    "Je ne veux pas annuler le rendez-vous. Je veux simplement changer l'heure." || speech_status=1

say -v Thomas -r 170 -o "$speech_test_dir/question.wav" \
    --file-format WAVE --data-format LEI16@16000 \
    'Le dossier est dans le bureau. Peux-tu fermer la fenêtre ?'
"$1" "$2" "$speech_test_dir/question.wav" \
    'Le dossier est dans le bureau. Peux-tu fermer la fenêtre ?' || speech_status=1

say -v Amélie -r 155 -o "$speech_test_dir/repetition.wav" \
    --file-format WAVE --data-format LEI16@16000 \
    'Je pense, je pense que nous pouvons commencer demain matin.'
"$1" "$2" "$speech_test_dir/repetition.wav" \
    'Je pense, je pense que nous pouvons commencer demain matin.' || speech_status=1
exit "$speech_status"
