// SPDX-License-Identifier: GPL-2.0
import QtQuick
import QtQuick.Controls as Controls
import org.kde.kirigami as Kirigami
import org.subsurfacedivelog.mobile 1.0

// A styled icon-only toolbar button for use in page footers.
// Usage:
//   SsrfToolButton { iconSource: "qrc:/icons/ic_add.svg"; onClicked: doSomething() }
//   SsrfToolButton { iconSource: "qrc:/icons/document-save.svg"; highlighted: true; onClicked: save() }
// Note: both app and Breeze icons are at qrc:/icons/...
Controls.ToolButton {
	id: root

	// highlighted (inherited from AbstractButton): set true to mark the primary/featured action.
	// Primary buttons are filled with primaryColor, the others use cardColor.

	property url iconSource
	property int diameter: root.highlighted ? 3 : 2
	width: Kirigami.Units.gridUnit * diameter
	height: Kirigami.Units.gridUnit * diameter

	// AI-generated (Claude)
	// Redesign: secondary buttons are light "cards" with a tinted icon and a soft
	// shadow, the primary (highlighted) button is filled with the theme color.
	contentItem: Item {
		Kirigami.Icon {
			source: root.iconSource
			anchors.centerIn: parent
			width: Kirigami.Units.iconSizes.smallMedium
			height: width
			isMask: true
			color: root.highlighted ? subsurfaceTheme.primaryTextColor : subsurfaceTheme.primaryColor
		}
	}

	background: Kirigami.ShadowedRectangle {
		readonly property color baseColor: root.highlighted ? subsurfaceTheme.primaryColor : subsurfaceTheme.cardColor
		color: root.pressed ? Qt.darker(baseColor, root.highlighted ? 1.3 : 1.08) : baseColor
		radius: height / 2
		shadow.size: Kirigami.Units.smallSpacing * 3
		shadow.yOffset: 2
		shadow.color: Qt.rgba(0, 0, 0, subsurfaceTheme.currentTheme === "Dark" ? 0.5 : 0.18)
	}
}
