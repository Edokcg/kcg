--ＣＸ 冀望皇龍カオス・バリアン
--CXyz Chaos Barian Hope Dragon
--Scripted by The Razgriz
local s,id=GetID()
function s.initial_effect(c)
	c:EnableReviveLimit()
	--Xyz Summon procedure: 3+ Level 7 monsters OR 1 "Number C" monster you control with a number between "101" and "107" in its name
	Xyz.AddProcedureX(c, nil, 7, 3, nil, nil, Xyz.InfiniteMats)
	
    local e01=Effect.CreateEffect(c)
	e01:SetType(EFFECT_TYPE_FIELD)
	e01:SetCode(EFFECT_XYZ_MATERIAL)
	e01:SetProperty(EFFECT_FLAG_IGNORE_IMMUNE)
	e01:SetRange(0xff&~LOCATION_MZONE)
	e01:SetTargetRange(LOCATION_MZONE,LOCATION_MZONE)
	e01:SetTarget(s.xyztg)
	e01:SetValue(function(e,ec,rc,tp) return rc==e:GetHandler() end)
	c:RegisterEffect(e01)
	local e02=e01:Clone()
	e02:SetCode(EFFECT_XYZ_LEVEL)
	e02:SetValue(function(e,mc,rc) return rc==e:GetHandler() and 7,mc:GetLevel() or mc:GetLevel() end)
	c:RegisterEffect(e02)

	--Gains 1000 ATK for each material attached to it
	local e1=Effect.CreateEffect(c)
	e1:SetType(EFFECT_TYPE_SINGLE)
	e1:SetProperty(EFFECT_FLAG_SINGLE_RANGE)
	e1:SetCode(EFFECT_UPDATE_ATTACK)
	e1:SetRange(LOCATION_MZONE)
	e1:SetValue(function(e,c)
		return c:GetOverlayCount()*1000
	end)
	c:RegisterEffect(e1)

	--While this card has a "Number C" monster as material, your opponent cannot add cards from the Deck to the hand, except by drawing them
	-- local e2=Effect.CreateEffect(c)
	-- e2:SetType(EFFECT_TYPE_FIELD)
	-- e2:SetProperty(EFFECT_FLAG_PLAYER_TARGET)
	-- e2:SetCode(EFFECT_CANNOT_TO_HAND)
	-- e2:SetRange(LOCATION_MZONE)
	-- e2:SetTargetRange(0,1)
	-- e2:SetCondition(function(e)
	-- 	return e:GetHandler():GetOverlayGroup():IsExists(Card.IsSetCard,1,nil,SET_NUMBER_C)
	-- end)
	-- e2:SetTarget(function(e,c,rp,re)
	-- 	return c:IsLocation(LOCATION_DECK)
	-- end)
	-- c:RegisterEffect(e2)

	--Once per turn: You can detach 1 material from this card; attach the top 2 cards of your opponent's Deck to this card
	local e3=Effect.CreateEffect(c)
	e3:SetDescription(aux.Stringid(id,1))
	e3:SetType(EFFECT_TYPE_IGNITION)
	e3:SetRange(LOCATION_MZONE)
	e3:SetCountLimit(1)
	e3:SetCost(Cost.DetachFromSelf(1))
	e3:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
		if chk==0 then return e:GetHandler():IsXyzMonster() and Duel.GetFieldGroupCount(1-tp,LOCATION_DECK,0)>=2 end
	end)
	e3:SetOperation(function(e,tp,eg,ep,ev,re,r,rp)
		local c=e:GetHandler()
		local g=Duel.GetDecktopGroup(1-tp,2)
		if c:IsRelateToEffect(e) and #g==2 then
			Duel.DisableShuffleCheck()
			Duel.Overlay(c,g)
		end
	end)
	c:RegisterEffect(e3)
	
	local e4=Effect.CreateEffect(c)
	e4:SetDescription(aux.Stringid(id,0))
	e4:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_O)
	e4:SetProperty(EFFECT_FLAG_DELAY)
	e4:SetCode(EVENT_TO_HAND)
	e4:SetRange(LOCATION_MZONE)
	e4:SetCondition(s.ncondition)
	e4:SetCost(s.ncost)
	e4:SetTarget(s.ntarget)
	e4:SetOperation(s.noperation)
	c:RegisterEffect(e4)

	--reattach
	local e8=Effect.CreateEffect(c)
	e8:SetDescription(aux.Stringid(id,5))
	e8:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_O)
	e8:SetCode(EVENT_PHASE+PHASE_STANDBY)
	e8:SetRange(LOCATION_MZONE)
	e8:SetCost(s.matcost)
	e8:SetTarget(s.mattg)
	e8:SetOperation(s.matop)
	c:RegisterEffect(e8)
end
s.listed_series={SET_NUMBER_C}

function s.xyztg(e,c)
	local no=c.xyz_number
	return c:IsFaceup() and ((no and no>=101 and no<=107 and c:IsSetCard(SET_NUMBER_C)) or c:GetLevel()==7)
end

function s.cfilter(c,tp)
	return c:IsControler(1-tp)
end
function s.ncondition(e,tp,eg,ep,ev,re,r,rp)
	return eg:IsExists(s.cfilter,1,nil,tp)
end
-- 過濾可用的「混沌No.」超量素材，且本回合未被此卡效果選過
function s.ovfilter(c,id)
	return c:IsSetCard(0x1048) and c:IsType(TYPE_MONSTER) and c:GetFlagEffect(id)==0
end
function s.ncost(e,tp,eg,ep,ev,re,r,rp,chk)
	local c=e:GetHandler()
	local g=c:GetOverlayGroup():Filter(s.ovfilter,nil,id)
	-- 檢查條件：必須有符合條件的「混沌No.」素材，且（能取除該素材 OR 能支付400 LP）
	if chk==0 then return #g>0 and (c:CheckRemoveOverlayCard(tp,1,REASON_COST) or Duel.CheckLPCost(tp,400)) end
	Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_SELECT)
	local tc=g:Select(tp,1,1,nil):GetFirst()
	-- 記錄選擇的素材（供本回合不可再選使用）
	e:SetLabelObject(tc)
	local b1=c:CheckRemoveOverlayCard(tp,1,REASON_COST)
	local b2=Duel.CheckLPCost(tp,400)
	local op=0
	if b1 and b2 then
		op=Duel.SelectOption(tp,aux.Stringid(id,2),aux.Stringid(id,3)) -- 1: 取除超量素材, 2: 支付400基本分
	elseif b1 then
		op=Duel.SelectOption(tp,aux.Stringid(id,2))
	else
		op=Duel.SelectOption(tp,aux.Stringid(id,3))+1
	end
	if op==0 then
		Duel.SendtoGrave(tc,REASON_COST)
	else
		Duel.PayLPCost(tp,400)
		tc:RegisterFlagEffect(id,RESET_EVENT+RESETS_STANDARD+RESET_PHASE+PHASE_END,0,1)
	end
end
function s.ntarget(e,tp,eg,ep,ev,re,r,rp,chk)
	local g=eg:Filter(s.cfilter,nil,tp)
	if chk==0 then return #g>0 end
	Duel.SetTargetCard(g)
end
function s.noperation(e,tp,eg,ep,ev,re,r,rp)
	local c=e:GetHandler()
	local g=Duel.GetTargetCards(e)
	if #g==0 then return end
	-- 讓加入手卡的卡（及其同名卡）在本次決鬥中不能使用
	for tc in aux.Next(g) do
		local e1=Effect.CreateEffect(c)
		e1:SetProperty(EFFECT_FLAG_CLIENT_HINT)
		e1:SetDescription(aux.Stringid(id,4))
		e1:SetType(EFFECT_TYPE_SINGLE)
		e1:SetCode(EFFECT_FORBIDDEN)
		tc:RegisterEffect(e1)
	end
end

function s.matcost(e,tp,eg,ep,ev,re,r,rp,chk)
	if chk==0 then return true end
	Duel.PayLPCost(tp,math.floor(Duel.GetLP(tp)/2))
end
function s.matfilter(c,tc,tid)
	return c:GetPreviousLocation()&LOCATION_OVERLAY~=0 and c:GetReasonEffect() and c:GetReasonEffect():GetHandler()==tc and c:GetTurnID()==tid-1
end
function s.mattg(e,tp,eg,ep,ev,re,r,rp,chk)
	local tid=Duel.GetTurnCount()
	if Duel.IsTurnPlayer(tp) then tid=tid-1 end
	if chk==0 then return Duel.IsExistingMatchingCard(s.matfilter,tp,LOCATION_GRAVE,LOCATION_GRAVE,1,nil,e:GetHandler(),tid) end
	local g=Duel.GetMatchingGroup(s.matfilter,tp,LOCATION_GRAVE,LOCATION_GRAVE,nil,e:GetHandler(),tid)
	Duel.SetOperationInfo(0,CATEGORY_LEAVE_GRAVE,g,#g,tp,0)
end
function s.matop(e,tp,eg,ep,ev,re,r,rp)
	local tid=Duel.GetTurnCount()
	if Duel.IsTurnPlayer(tp) then tid=tid-1 end
	local c=e:GetHandler()
	local g=Duel.GetMatchingGroup(s.matfilter,tp,LOCATION_GRAVE,LOCATION_GRAVE,nil,c,tid)
	if c:IsRelateToEffect(e) then
		Duel.Overlay(c,g)
	end
end