#!/bin/bash
#set -x


function  organizeFilesByMonthAndYear {
FOLDER=$1
RESULT_FOLDER=$2
CUT_LEVEL=${3:-7}

for file in "$FOLDER"/*
do
    if [ "${file: -4}" == ".jpg" ] || [ "${file: -4}" == ".mp4" ] || [ "${file: -4}" == ".MP4" ] || [ "${file: -5}" == ".jpeg" ] || [ "${file: -4}" == ".MOV" ] || [ "${file: -5}" == ".JPEG" ]; then
        YEAR=$(stat -c %y "$file" | cut -d '-' -f 1)
        MONTH=$(stat -c %y "$file" | cut -d '-' -f 2)
        NEW_FOLDER_NAME=$RESULT_FOLDER/$YEAR-$MONTH
        FILE_NAME=$(echo "$file" | cut -d '/' -f "$CUT_LEVEL")
        mkdir -p "$NEW_FOLDER_NAME"
        mv "$file" "$NEW_FOLDER_NAME"/"$FILE_NAME"
        echo "Moved $file to $NEW_FOLDER_NAME/$FILE_NAME"
    fi
done

}

function removeFromPhone2 {
FOLDER=$1

echo "Borrando de $FOLDER"

# Obtener la lista de archivos y fechas
adb shell "find \"$FOLDER\" -type f" | while read -r FILE_PATH; do
    # Obtener la fecha del archivo usando stat
    FILE_DATE=$(adb shell "stat -c %Y \"$FILE_PATH\"")

    # Verificar si la fecha pudo ser extraída
    if [[ -z "$FILE_DATE" ]]; then
        echo "No se pudo obtener la fecha de: $FILE_PATH"
        continue
    fi

    # Comparar la fecha del archivo con el umbral
    if [ "$FILE_DATE" -lt "$DATE_THRESHOLD_TS" ]; then
        echo "Eliminando: $FILE_PATH"
        adb shell "rm \"$FILE_PATH\""
    fi
done
}

function removeFromPhone() {
    FOLDER=$1
    DRY_RUN=false
    echo "Borrando de $FOLDER"

    adb shell "
        FOLDER=\"$FOLDER\"
        TH=\"$DATE_THRESHOLD_TS\"
        DRY_RUN=\"$DRY_RUN\"

        find \"\$FOLDER\" -type f | while IFS= read -r f; do
            ts=\$(stat -c %Y \"\$f\" 2>/dev/null) || ts=
            [ -z \"\$ts\" ] && { echo \"No se pudo obtener la fecha de: \$f\"; continue; }

            if [ \"\$ts\" -lt \"\$TH\" ]; then
                if [ \"\$DRY_RUN\" = true ]; then
                    echo \"(dry-run) Eliminaría: \$f\"
                else
                    rm -f \"\$f\" && echo \"Eliminado: \$f\" || echo \"Error al borrar: \$f\" 1>&2                    
                fi
            fi
        done
    "
}


# Using adb to extract images and videos from the phone.

adb devices

DESTINATION_FOLDER="Organizar"
DATE_THRESHOLD="2023-01-01"
ONLY_DELETE=false

#Extract Whattsapp Images and Videos
WHATSAPP_FOLDER="/storage/self/primary/Android/media/com.whatsapp/WhatsApp/Media"
DESTINATION_FOLDER_WHATSAPP_IMAGES="$DESTINATION_FOLDER/WhatsAppImages"
DESTINATION_FOLDER_WHATSAPP_VIDEOS="$DESTINATION_FOLDER/WhatsAppVideos"

if ! [[ "$ONLY_DELETE" == "true" ]]; then
  adb pull -a "$WHATSAPP_FOLDER/WhatsApp Images" $DESTINATION_FOLDER/.
  mv $DESTINATION_FOLDER/WhatsApp\ Images $DESTINATION_FOLDER_WHATSAPP_IMAGES
  organizeFilesByMonthAndYear $DESTINATION_FOLDER_WHATSAPP_IMAGES $DESTINATION_FOLDER/result
  organizeFilesByMonthAndYear $DESTINATION_FOLDER_WHATSAPP_IMAGES/Sent $DESTINATION_FOLDER/result 8
  rm -r $DESTINATION_FOLDER_WHATSAPP_IMAGES/Private
  rm -r $DESTINATION_FOLDER_WHATSAPP_IMAGES/Sent
  rm -r $DESTINATION_FOLDER_WHATSAPP_IMAGES

  adb pull -a "$WHATSAPP_FOLDER/WhatsApp Video" $DESTINATION_FOLDER/.
  mv $DESTINATION_FOLDER/WhatsApp\ Video $DESTINATION_FOLDER_WHATSAPP_VIDEOS
  organizeFilesByMonthAndYear $DESTINATION_FOLDER_WHATSAPP_VIDEOS $DESTINATION_FOLDER/result
  organizeFilesByMonthAndYear $DESTINATION_FOLDER_WHATSAPP_VIDEOS/Sent $DESTINATION_FOLDER/result 8
  rm -r $DESTINATION_FOLDER_WHATSAPP_VIDEOS/Private
  rm -r $DESTINATION_FOLDER_WHATSAPP_VIDEOS/Sent
  rm -r $DESTINATION_FOLDER_WHATSAPP_VIDEOS
fi

# Borrar fotos del teléfono anteriores a la fecha
# Convertir la fecha límite en formato Unix timestamp
DATE_THRESHOLD_TS=$(date -d "$DATE_THRESHOLD" +%s)
echo "Eliminando fotos anteriores a $DATE_THRESHOLD - $DATE_THRESHOLD_TS"

removeFromPhone "$WHATSAPP_FOLDER/WhatsApp Images"
removeFromPhone "$WHATSAPP_FOLDER/WhatsApp Images/Private"
removeFromPhone "$WHATSAPP_FOLDER/WhatsApp Images/Sent"
removeFromPhone "$WHATSAPP_FOLDER/WhatsApp Video"
removeFromPhone "$WHATSAPP_FOLDER/WhatsApp Video/Private"
removeFromPhone "$WHATSAPP_FOLDER/WhatsApp Video/Sent"
removeFromPhone "$WHATSAPP_FOLDER/WhatsApp Animated Gifs"
removeFromPhone "$WHATSAPP_FOLDER/WhatsApp Audio"

#Extract Telegram
TELEGRAM_FOLDER="/storage/self/primary/Android/media/org.telegram.messenger/Telegram"
DESTINATION_FOLDER_TELEGRAM_IMAGES="$DESTINATION_FOLDER/TelegramImages"
DESTINATION_FOLDER_TELEGRAM_VIDEOS="$DESTINATION_FOLDER/TelegramVideos"

if ! [[ "$ONLY_DELETE" == "true" ]]; then
  adb pull -a "$TELEGRAM_FOLDER/Telegram Images" $DESTINATION_FOLDER/.
  mv $DESTINATION_FOLDER/Telegram\ Images $DESTINATION_FOLDER_TELEGRAM_IMAGES
  organizeFilesByMonthAndYear $DESTINATION_FOLDER_TELEGRAM_IMAGES $DESTINATION_FOLDER/result
  rm -r $DESTINATION_FOLDER_TELEGRAM_IMAGES

  adb pull -a "$TELEGRAM_FOLDER/Telegram Video" $DESTINATION_FOLDER/.
  mv $DESTINATION_FOLDER/Telegram\ Video $DESTINATION_FOLDER_TELEGRAM_VIDEOS
  organizeFilesByMonthAndYear $DESTINATION_FOLDER_TELEGRAM_VIDEOS $DESTINATION_FOLDER/result
  rm -r $DESTINATION_FOLDER_TELEGRAM_VIDEOS
fi

removeFromPhone "$TELEGRAM_FOLDER/Telegram Images"
removeFromPhone "$TELEGRAM_FOLDER/Telegram Video"

#Extrac Camera Photos
CAMERA_FOLDER="/storage/self/primary/DCIM/Camera"

if ! [[ "$ONLY_DELETE" == "true" ]]; then
  adb pull -a "/storage/self/primary/DCIM/Camera" $DESTINATION_FOLDER/.
  organizeFilesByMonthAndYear $DESTINATION_FOLDER/Camera $DESTINATION_FOLDER/result  
  rm -r $DESTINATION_FOLDER/Camera
fi

removeFromPhone "$CAMERA_FOLDER"

