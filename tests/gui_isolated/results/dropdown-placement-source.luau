local function calculatePopup(viewportX,viewportY,buttonX,buttonY,buttonW,buttonH,optionCount,mobile)
 local workspace={CurrentCamera={ViewportSize={X=viewportX,Y=viewportY}}}
 local bootViewport={X=viewportX,Y=viewportY}
 local isMobile=mobile
 local values={}
 for i=1,optionCount do table.insert(values,{value=tostring(i)}) end
 local choiceRowHeight=isMobile and 42 or 34
 local chooseButton={AbsolutePosition={X=buttonX,Y=buttonY},AbsoluteSize={X=buttonW,Y=buttonH}}
local viewport = workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize or bootViewport
            local popupMargin = isMobile and 10 or 20
            local availableWidth = math.max(1, viewport.X - popupMargin * 2)
            local width = math.min(isMobile and 420 or 360, availableWidth)
            local contentHeight = #values * (choiceRowHeight + 3) + 64
            local viewportHeight = math.max(128, viewport.Y - (isMobile and 20 or 24))
            local height = math.min(isMobile and 420 or 380, viewportHeight,
                math.max(isMobile and 128 or 148, contentHeight))
            local x = math.clamp(chooseButton.AbsolutePosition.X + chooseButton.AbsoluteSize.X - width, popupMargin, math.max(popupMargin, viewport.X - width - popupMargin))
            local y = chooseButton.AbsolutePosition.Y + chooseButton.AbsoluteSize.Y + 4
            if y + height > viewport.Y - 8 then
                y = math.max(8, chooseButton.AbsolutePosition.Y - height - 4)
            end
 return x,y,width,height
end
local x,y,w,h=calculatePopup(800,600,250,280,200,30,3,false)
assert(w==360 and h==175 and x==90 and y==314,"desktop popup should open below with expected bounds")
print("PASS desktop dropdown popup placement below anchor")
local topX,topY,topW,topH=calculatePopup(800,600,250,550,200,30,3,false)
assert(topY==371 and topY+topH<=592,"popup near bottom should flip above and remain in viewport")
print("PASS dropdown popup flips above when bottom space is insufficient")
local narrowX,narrowY,narrowW,narrowH=calculatePopup(220,180,205,140,100,25,4,false)
assert(narrowX>=20 and narrowX+narrowW<=200 and narrowY>=8 and narrowY+narrowH<=172,"narrow viewport popup escaped margins")
print("PASS dropdown popup fits narrow viewport margins")
local mobileX,mobileY,mobileW,mobileH=calculatePopup(320,568,100,500,180,32,2,true)
assert(mobileX>=10 and mobileX+mobileW<=310 and mobileY>=8 and mobileY+mobileH<=560,"mobile popup escaped viewport")
print("PASS mobile dropdown popup fits viewport")