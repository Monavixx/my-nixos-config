import QtQuick
import qs.core
import qs.components
import qs.services

BarButton {
    id: root

    active: popup.open

    BarIcon {
        text: Audio.muted || Audio.volume < 0.01 ? "\uf026" : Audio.volume < 0.5 ? "\uf027" : "\uf028"
        color: Audio.muted ? Theme.fgMuted : Theme.fg
    }
    BarText {
        text: Math.round(Audio.volume * 100) + "%"
        color: Audio.muted ? Theme.fgMuted : Theme.fg
    }

    onClicked: m => {
        if (m.button === Qt.LeftButton)
            popup.toggle();
        else
            Audio.toggleMute();
    }
    onScrolled: w => {
        const step = w.angleDelta.y < 0 ? 0.01 : -0.01;
        Audio.setVolume(Audio.volume + step);
    }

    VolumePopup {
        id: popup
        anchorItem: root
    }
}
