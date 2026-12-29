import QtQuick

// The frame belongs to the underside of the tiling space. No part of this
// surface accepts pointer, touch, focus, or a reservation at the screen edge.
Item {
    id:rail
    readonly property var host:parent
    readonly property var book:host.book
    readonly property string wood:"file://"+book.project+"/study/willow.png"
    readonly property string place:book.roads[book.current-1]??""
    // The little stones are cut in pairs. Their colour follows the
    // settlement, independently of which program has focus.
    readonly property color stone:["#6d994c","#cb9551","#69bfbb","#b49080","#9cbf86",
             "#ddb767","#8baed1","#c5c8b8","#dd684a","#65a3b2"][book.current-1]??"#6daf97"
    // Hyprland does not send geometry on every keyboard resize or swap.
    // Let the compositor fit the window border to its owner. A continuous
    // piece of hide under all the leaves never needs to locate the split.
    readonly property real opening:Math.max(0,(width-host.clearance)*.5)
    readonly property int side:14
    readonly property bool settled:width>=640 && height>=380 && place.length>0
    visible:settled

    // One small shared source. Qt's software renderer does not generate
    // the mip levels that the same marquetry uses on the stand.
    component Grain: Item {
        id:g
        property int field:3
        clip:true
        Image {
            source:rail.wood
            sourceSize:Qt.size(270,180)
            smooth:true
            x:-g.width*.006;y:-height*.25*(g.field+.044)
            width:g.width*1.012;height:g.height*4.38
        }
    }
    component Ornament: Grain {field:1}
    component Fillet: Item {
        id:rim
        property real span
        property int turn:0
        property bool carved:true
        width:span
        height:rail.side
        transformOrigin:Item.TopLeft
        rotation:turn
        clip:true
        Rectangle {anchors.fill:parent;color:"#1a100b"}
        Grain {anchors.fill:parent;opacity:.61}
        Rectangle {
            anchors.fill:parent
            gradient:Gradient {
                GradientStop {position:0;color:"#e0070402"}
                GradientStop {position:.11;color:"#5de2b977"}
                GradientStop {position:.24;color:"#500c0905"}
                GradientStop {position:.68;color:"#590d0a07"}
                GradientStop {position:.93;color:"#68382512"}
                GradientStop {position:1;color:"#e50b0805"}
            }
        }
        Rectangle {y:2.4;height:1;width:parent.width;color:"#76734027"}
        Rectangle {y:4;height:.86;width:parent.width;color:"#83c29555"}
        Rectangle {y:9.4;height:1;width:parent.width;color:"#81db9d58"}
        Rectangle {y:10.5;height:2;width:parent.width;color:"#96090401"}
        Repeater {
            model:rim.carved?2:0
            Item {
                id:twigs
                required property int index
                x:index===1?rim.width-width:0
                width:Math.min(242,rim.span*.485);height:rim.height
                transform:Scale {origin.x:twigs.width*.5;xScale:twigs.index===1?-1:1}
                Ornament {anchors.fill:parent}
                Rectangle {
                    anchors.fill:parent
                    gradient:Gradient {
                        orientation:Gradient.Horizontal
                        GradientStop {position:0;color:"#040b0805"}
                        GradientStop {position:.61;color:"#190b0805"}
                        GradientStop {position:1;color:"#f51e110b"}
                    }
                }
            }
        }
    }

    // The space between the leaves is soft, like the inside of the writing
    // case. The flying leaves can show the study through the lining.
    Rectangle {
        anchors.fill:parent
        anchors.margins:rail.side-1
        color:"#8e21140c"
        Image {
            anchors.fill:parent
            source:"file://"+rail.book.project+"/study/brown_leather.jpg"
            sourceSize:Qt.size(276,276)
            fillMode:Image.Tile
            opacity:.33;smooth:true
        }
    }
    Fillet { x:0;y:0;span:rail.width }
    Fillet { x:rail.width;y:0;span:rail.height;turn:90 }
    Fillet { x:0;y:rail.height;span:rail.height;turn:-90 }
    Fillet { x:rail.opening;y:rail.height;span:rail.opening;turn:180 }
    Fillet { x:rail.width;y:rail.height;span:rail.opening;turn:180 }

    component Setting: Item {
        id:jewel
        property bool lit:false
        width:13;height:width
        Rectangle {
            anchors.fill:parent;radius:width/2
            border.color:"#280f08";border.width:1
            gradient:Gradient {
                GradientStop {position:0;color:"#fde2a1"}
                GradientStop {position:.44;color:"#8e5128"}
                GradientStop {position:.77;color:"#4c2817"}
                GradientStop {position:1;color:"#daa370"}
            }
        }
        Rectangle {
            width:parent.width*.62;height:width;radius:width/2
            anchors.centerIn:parent;border.color:"#ca9053";border.width:.85
            gradient:Gradient {
                GradientStop {position:0;color:"#0c2222"}
                GradientStop {position:.67;color:jewel.lit?rail.stone:Qt.darker(rail.stone,1.36)}
                GradientStop {position:1;color:"#0c241e"}
            }
        }
        Rectangle {
            x:parent.width*.344;y:parent.height*.261
            width:parent.width*.153;height:width;radius:width*.5
            color:jewel.lit?"#fffde0":"#dcebd5"
        }
    }

    Repeater {
        model:4
        Setting {
            required property int index
            x:index%2===0?2:rail.width-19
            y:index<2?2:rail.height-19
            width:17
        }
    }
    Item {
        id:stamp
        anchors.horizontalCenter:parent.horizontalCenter
        width:Math.min(315,rail.width*.397)
        height:rail.side
        Rectangle {
            anchors.fill:parent;radius:height*.5
            color:"#452510";border.width:1;border.color:"#764421"
        }
        Ornament {
            anchors.fill:parent;anchors.margins:.6
            field:0
        }
        Rectangle {
            anchors.centerIn:parent
            height:rail.side
            width:Math.min(stamp.width*.60,Math.max(114,title.implicitWidth+30))
            radius:7
            color:"#250f09";border.width:1;border.color:"#a67e4f"
            Rectangle {
                anchors.fill:parent;anchors.margins:1
                radius:height*.5
                gradient:Gradient {
                    GradientStop {position:0;color:"#1b1712"}
                    GradientStop {position:.29;color:"#0d1b1d"}
                    GradientStop {position:.87;color:"#192825"}
                    GradientStop {position:1;color:"#0e1616"}
                }
            }
            Text {
                id:title
                anchors.centerIn:parent
                textFormat:Text.PlainText
                font.family:rail.host.face
                anchors.verticalCenterOffset:.6
                font.pixelSize:11
                font.weight:Font.DemiBold
                font.letterSpacing:1.43
                font.hintingPreference:Font.PreferVerticalHinting
                text:rail.place.toUpperCase()
                color:"#ffe9ba"
            }
            Repeater {
                model:2
                Setting {
                    required property int index
                    width:11;x:index===0?-4:parent.width-width+4
                    anchors.verticalCenter:parent.verticalCenter
                    lit:true
                }
            }
        }
        Rectangle {height:.84;width:parent.width-17;y:.1;anchors.horizontalCenter:parent.horizontalCenter;color:"#bdd2a463"}
        Rectangle {height:.8;width:parent.width-17;y:parent.height-1;anchors.horizontalCenter:parent.horizontalCenter;color:"#aaefcd92"}
        Repeater {
            model:2
            Setting {
                required property int index
                width:13;x:index===0?-2:stamp.width-width+2
                anchors.verticalCenter:parent.verticalCenter
            }
        }
    }
}
