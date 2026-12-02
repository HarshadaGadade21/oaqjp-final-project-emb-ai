#!/bin/bash
PY=$(command -v python3.11 || command -v python3)
$PY -m pip install -q requests flask pylint >/dev/null 2>&1
echo "========== Q3: 2b_application_creation =========="
$PY transcript.py 2b_application_creation "from EmotionDetection.emotion_detection import emotion_detector" "emotion_detector('I love this new technology.')"
echo "========== Q5: 3b_formatted_output_test =========="
$PY transcript.py 3b_formatted_output_test "from EmotionDetection.emotion_detection import emotion_detector" "emotion_detector('I am so happy I am doing this')"
echo "========== Q7: 4b_packaging_test =========="
$PY transcript.py 4b_packaging_test "from EmotionDetection import emotion_detector" "emotion_detector.emotion_detector('I hate working long hours')"
echo "========== Q9: 5b_unit_testing_result =========="
{ echo "$ python3.11 test_emotion_detection.py"; $PY test_emotion_detection.py 2>&1; } | tee 5b_unit_testing_result
echo "========== Q16: 8b_static_code_analysis =========="
{ echo "$ pylint server.py"; $PY -m pylint server.py 2>&1; } | tee 8b_static_code_analysis
echo "========== DONE: now run:  $PY server.py   then Launch Application on port 5000 =========="
