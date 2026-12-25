function CityMind
% CityMind: MATLAB urban disaster-response simulation (single-file prototype).
% Save as CityMind.m, set MATLAB Current Folder here, and run: CityMind
% Base MATLAB only. Synthetic educational simulation; not a live city twin.
clc; close all;
cfg.rows=7; cfg.cols=9; cfg.nAmb=4; cfg.nCrews=3; cfg.maxTicks=300;
cfg.pause=0.035; cfg.incidentRate=0.010; cfg.sceneMin=3; cfg.sceneMax=7;
cfg.repairMin=12; cfg.repairMax=28; cfg.seed=17; cfg.logLines=9;
rng(cfg.seed);
S=makeCity(cfg); running=false; strategy=2; historyTime=[]; historyActive=[]; historyResolved=[];
lastScenario=1; lastStrategy=2;
fig=figure('Name','CityMind | Urban Disaster Response Simulator','NumberTitle','off',...
    'Color',[.075 .09 .125],'Position',[50 45 1450 850],'MenuBar','figure',...
    'ToolBar','figure','CloseRequestFcn',@closeApp);
ax=axes('Parent',fig,'Units','normalized', ...
    'Position',[.035 .19 .59 .74]);
panel=uipanel('Parent',fig,'Units','normalized','Position',[.65 .29 .33 .64],...
    'BackgroundColor',[.12 .145 .19],'ForegroundColor',[.92 .95 1],...
    'Title','CITYMIND CONTROL CENTER','FontSize',12,'FontWeight','bold');
axM=axes('Parent',fig,'Units','normalized','Position',[.675 .075 .29 .18]);
logPanel=uipanel('Parent',fig,'Units','normalized','Position',[.65 .015 .33 .25],...
    'BackgroundColor',[.12 .145 .19],'ForegroundColor',[.92 .95 1],'Title','EVENT LOG');
logBox=uicontrol(logPanel,'Style','listbox','Units','normalized','Position',[.025 .06 .95 .88],...
    'String',{'CityMind initialised'},'BackgroundColor',[.07 .09 .12],...
    'ForegroundColor',[.84 .90 .98],'FontName','Consolas','FontSize',9);
label(panel,[.04 .91 .92 .045],'DISASTER SCENARIO');
scenario=uicontrol(panel,'Style','popupmenu','Units','normalized','Position',[.04 .855 .92 .055],...
    'String',{'No disaster','Flood / road closures','Power outage','Compound disaster'},...
    'Value',1,'BackgroundColor',[1 1 1],'ForegroundColor',[.08 .10 .14],'FontSize',10);
label(panel,[.04 .79 .92 .045],'RESPONSE STRATEGY');
strategyMenu=uicontrol(panel,'Style','popupmenu','Units','normalized', ...
    'Position',[.04 .735 .92 .055], ...
    'String',{ ...
    'Baseline: Nearest / Shortest | Best for simple, low-urgency situations', ...
    'Improved: Urgency + Travel Time | Best for complex, multi-incident disasters'}, ...
    'Value',2, ...
    'BackgroundColor',[1 1 1], ...
    'ForegroundColor',[.08 .10 .14], ...
    'FontSize',9);
label(panel,[.04 .665 .92 .04],'ROAD CLOSURE SEVERITY');
severity=uicontrol(panel,'Style','slider','Units','normalized','Position',[.04 .635 .67 .035],...
    'Min',.05,'Max',.28,'Value',.16,'BackgroundColor',[.22 .27 .34]);
severityLabel=label(panel,[.74 .625 .22 .05],'16%');
label(panel,[.04 .575 .44 .04],'AMBULANCES');
ambMenu=uicontrol(panel,'Style','popupmenu','Units','normalized', ...
    'Position',[.04 .535 .42 .05], ...
    'String',{'2','3','4','5','6'},'Value',3, ...
    'BackgroundColor',[1 1 1], ...
    'ForegroundColor',[.08 .10 .14], ...
    'Callback',@changeAmbulanceCount);
label(panel,[.52 .575 .44 .04],'INCIDENT RATE');
rateMenu=uicontrol(panel,'Style','popupmenu','Units','normalized','Position',[.52 .535 .44 .05],...
    'String',{'Low','Medium','High'},'Value',2,'BackgroundColor',[1 1 1],...
    'ForegroundColor',[.08 .10 .14]);
bStart=button(panel,[.04 .455 .28 .06],'START',[.12 .62 .39],@startSim);
bStep=button(panel,[.36 .455 .28 .06],'STEP',[.23 .32 .43],@stepSim);
bStop=button(panel,[.68 .455 .28 .06],'STOP',[.68 .25 .25],@stopSim);
bReset=button(panel,[.04 .38 .92 .055],'RESET / NEW SCENARIO',[.25 .34 .43],@resetSim);
status=uicontrol(panel,'Style','text','Units','normalized','Position',[.04 .315 .92 .045],...
    'String','Ready. Choose a scenario and press Start.','BackgroundColor',[.12 .145 .19],...
    'ForegroundColor',[.30 .95 .65],'HorizontalAlignment','left','FontSize',9,'FontWeight','bold');
metrics=uicontrol(panel,'Style','text','Units','normalized','Position',[.04 .105 .92 .195],...
    'String','','BackgroundColor',[.12 .145 .19],'ForegroundColor',[.91 .94 .98],...
    'HorizontalAlignment','left','FontName','Consolas','FontSize',9);
set(severity,'Callback',@(~,~)set(severityLabel,'String',sprintf('%d%%',round(100*get(severity,'Value')))));
set(fig,'SizeChangedFcn',@(~,~)drawnow);
seedIncidents(); drawAll(); updateMetrics(); addLog('City initialised. Select a scenario and press START.');

    function changeAmbulanceCount(~,~)
        if running
            set(status,'String', ...
                'Stop the simulation before changing ambulance count.');
            return;
        end
        % Read the selected number from the dropdown.
        cfg.nAmb = get(ambMenu,'Value') + 1;
        % Rebuild the city with the selected ambulance count.
        resetFromControls();
        % Redraw the graph immediately.
        drawAll();
        updateMetrics();
        set(status,'String', ...
            sprintf('%d ambulances displayed. Press START to begin.',cfg.nAmb));
    end

    function startSim(~,~)
        if running, return; end
        if S.time == 0 || ...
                lastScenario ~= get(scenario,'Value') || ...
                lastStrategy ~= get(strategyMenu,'Value')
            resetFromControls();
            % Apply the selected disaster only when starting the simulation.
            sc = get(scenario,'Value');
            if sc == 2 || sc == 4
                S = applyFlood(S,get(severity,'Value'));
            end
            if sc == 3 || sc == 4
                S = applyPower(S);
            end
            names = {'No disaster','Flood / road closures', ...
                'Power outage','Compound disaster'};
            S.scenario = names{sc};
            drawAll();
            updateMetrics();
        end
        running=true; set(status,'String','Simulation running...'); drawnow;
        while running && ishandle(fig) && S.time<cfg.maxTicks
            tick(); drawAll(); updateMetrics(); drawnow; pause(cfg.pause);
        end
        running=false;
        if ishandle(fig)
            if S.time>=cfg.maxTicks, set(status,'String','Simulation complete. Reset to run again.');
            else, set(status,'String','Paused. Press START to continue or STEP for one tick.'); end
        end
    end

    function stepSim(~,~)
        if running, return; end
        if S.time==0, resetFromControls(); end
        if S.time<cfg.maxTicks, tick(); drawAll(); updateMetrics();
            set(status,'String',sprintf('Paused at tick %d.',S.time));
        else, set(status,'String','Simulation complete. Reset to run again.'); end
    end

    function stopSim(~,~)
        running=false;
        if ishandle(status), set(status,'String','Stop requested; pausing after current tick.'); end
    end

    function resetSim(~,~)
        running = false;
        resetFromControls();
        set(status,'String', ...
            'Clean city ready. Press START to begin.');
    end

    function closeApp(~,~)
        running=false; if ishandle(fig), delete(fig); end
    end

    function resetFromControls()
        % Stop any previous run.
        running = false;
        % Read current settings.
        cfg.nAmb = get(ambMenu,'Value') + 1;
        rates = [0.02 0.05 0.10];
        cfg.incidentRate = rates(get(rateMenu,'Value'));
        strategy = get(strategyMenu,'Value');
        lastScenario = get(scenario,'Value');
        lastStrategy = strategy;
        % Rebuild a completely clean city.
        % No disaster effects are applied during reset.
        S = makeCity(cfg);
        % Clear simulation history.
        historyTime = [];
        historyActive = [];
        historyResolved = [];
        % Create initial incidents in the clean city.
        seedIncidents();
        % Clear previous event messages.
        set(logBox,'String',{'[000] New simulation ready.'},'Value',1);
        addLog('City reset to normal conditions.');
        % Refresh dashboard.
        drawAll();
        updateMetrics();
        set(status,'String', ...
            'Clean city ready. Press START to begin the selected scenario.');
    end

    function seedIncidents()
        if ~isempty(S.incidents), return; end
        for q=1:3
            node=randi(size(S.coords,1));
            while ismember(node,S.hospitals), node=randi(size(S.coords,1)); end
            S.incidents(end+1)=newIncident(S.nextId,node,randi([1 3]),S.time); %#ok<AGROW>
            S.nextId=S.nextId+1;
        end
    end

    function tick()
        S.time=S.time+1;
        % Restore traffic signals when their repair timers expire.
        offlineNodes = find(S.powerNode & ~S.signalUp);
        for kk = offlineNodes(:)'
            if S.signalRepairLeft(kk) > 0
                S.signalRepairLeft(kk) = S.signalRepairLeft(kk) - 1;
            end
            if S.signalRepairLeft(kk) <= 0
                S.signalUp(kk) = true;
                S.signalRepairLeft(kk) = 0;
                addLog(sprintf( ...
                    'Traffic signal at node %d restored to ONLINE.', kk));
            end
        end
        if rand<cfg.incidentRate
            node=randi(size(S.coords,1));
            if ~ismember(node,S.hospitals)
                S.incidents(end+1)=newIncident(S.nextId,node,randi([1 3]),S.time); %#ok<AGROW>
                addLog(sprintf('Incident I%d reported; severity %d.',S.nextId,S.incidents(end).severity));
                S.nextId=S.nextId+1;
            end
        end
        S.edgeLoad(:)=0;
        for a=1:numel(S.ambulances)
            A=S.ambulances(a);
            if any(strcmp(A.status,{'toIncident','toHospital'})) && A.routeIndex<numel(A.route)
                e=edgeIndex(S.edges,A.route(A.routeIndex),A.route(A.routeIndex+1));
                if e>0, S.edgeLoad(e)=S.edgeLoad(e)+1; end
            end
        end
        S.congestion=min(2,.10*S.trafficDemand+.25*S.edgeLoad);
        S=dispatchWaiting(S,strategy);
        for a=1:numel(S.ambulances)
            A=S.ambulances(a);
            switch A.status
                case {'toIncident','toHospital'}
                    if A.routeIndex<numel(A.route)
                        nxt=A.route(A.routeIndex+1); e=edgeIndex(S.edges,A.node,nxt);
                        if e==0 || S.closed(e)
                            if strcmp(A.status,'toIncident'), target=incidentNode(A.target);
                            else, target=A.hospital; end
                            p=shortestPath(S,A.node,target);
                            if isempty(p)
                                A.previousLeg=A.status; A.status='stranded';
                                addLog(sprintf('A%d has no route; stranded.',A.id));
                                S.ambulances(a)=A; continue;
                            end
                            A.route=p; A.routeIndex=1; A.edgeRemaining=0;
                            addLog(sprintf('A%d rerouted around disruption.',A.id));
                        end
                        if A.edgeRemaining<=0
                            e=edgeIndex(S.edges,A.route(A.routeIndex),A.route(A.routeIndex+1));
                            A.edgeRemaining=edgeTime(S,e);
                        end
                        A.edgeRemaining=A.edgeRemaining-1;
                        if A.edgeRemaining<=0
                            A.routeIndex=A.routeIndex+1; A.node=A.route(A.routeIndex);
                        end
                    end
                    if A.routeIndex>=numel(A.route) && A.node==A.route(end)
                        if strcmp(A.status,'toIncident')
                            ii=find([S.incidents.id]==A.target,1);
                            if ~isempty(ii)
                                S.incidents(ii).status='onScene';
                                S.incidents(ii).sceneArrival=S.time;
                                A.status='onScene'; A.sceneLeft=randi([cfg.sceneMin cfg.sceneMax]);
                                addLog(sprintf('A%d reached I%d; scene assessment started.',A.id,A.target));
                            else, A=releaseAmb(A); end
                        else
                            ii=find([S.incidents.id]==A.target,1);
                            if ~isempty(ii)
                                S.incidents(ii).status='resolved'; S.incidents(ii).resolvedTime=S.time;
                                S.incidents(ii).responseTime=S.incidents(ii).sceneArrival-S.incidents(ii).created;
                                S.response(end+1)=S.incidents(ii).responseTime;
                                S.transport(end+1)=S.time-S.incidents(ii).sceneArrival;
                                S.resolved=S.resolved+1;
                                addLog(sprintf('I%d transported to H%d and resolved.',A.target,A.hospital));
                            end
                            % Save the hospital before releaseAmb clears the trip details.
                            hospitalNode = A.hospital;
                            A = releaseAmb(A);
                            % Keep the ambulance at its destination hospital.
                            A.node = hospitalNode;
                            A.route = hospitalNode;
                            A.routeIndex = 1;
                            addLog(sprintf('Ambulance A%d is available at hospital node %d.', ...
                                A.id, hospitalNode));
                        end
                    end
                case 'onScene'
                    A.sceneLeft=A.sceneLeft-1;
                    if A.sceneLeft<=0
                        [h,p]=nearestHospital(S,A.node);
                        if isempty(p)
                            A.previousLeg='toHospital'; A.status='stranded';
                            addLog(sprintf('A%d cannot reach any hospital.',A.id));
                        else
                            A.hospital=h; A.route=p; A.routeIndex=1; A.edgeRemaining=0;
                            A.status='toHospital';
                            ii=find([S.incidents.id]==A.target,1);
                            if ~isempty(ii), S.incidents(ii).status='transporting'; end
                            addLog(sprintf('A%d transporting I%d to hospital H%d.',A.id,A.target,nearestHospitalNumber(S,h)));
                        end
                    end
                case 'stranded'
                    if strcmp(A.previousLeg,'toHospital')
                        [h,p]=nearestHospital(S,A.node);
                        if ~isempty(p), A.hospital=h; A.route=p; A.routeIndex=1; A.edgeRemaining=0; A.status='toHospital'; end
                    else
                        p=shortestPath(S,A.node,incidentNode(A.target));
                        if ~isempty(p), A.route=p; A.routeIndex=1; A.edgeRemaining=0; A.status='toIncident'; end
                    end
            end
            S.ambulances(a)=A;
        end
        for c=1:numel(S.crews)
            C=S.crews(c);
            if C.active
                C.left=C.left-1;
                if C.left<=0
                    S.closed(C.edge)=false; S.repairAssigned(C.edge)=false;
                    addLog(sprintf('Repair crew %d reopened R%d.',C.id,C.edge));
                    % Reconsider routes after the road network changes.
                    rerouteAmbulancesAfterRoadChange();
                    C.active=false; C.edge=0;
                end
            else
                damaged = find(S.closed & ~S.repairAssigned);
                if ~isempty(damaged)
                    e = chooseRepairEdge(S, damaged);
                    C.edge = e;
                    C.left = randi([cfg.repairMin cfg.repairMax]);
                    C.active = true;
                    S.repairAssigned(e) = true;
                    addLog(sprintf('Repair crew %d assigned to road %d%s.', ...
                        C.id, e, repairPriorityLabel(S, e)));
                end
            end
            S.crews(c)=C;
        end
        historyTime(end+1)=S.time;
        historyActive(end+1)=sum(~strcmp({S.incidents.status},'resolved'));
        historyResolved(end+1)=S.resolved;
    end

    function eBest = chooseRepairEdge(s, damagedEdges)
        bestScore = -inf;
        eBest = damagedEdges(1);
        unresolved = find(~strcmp({s.incidents.status}, 'resolved'));
        for ee = damagedEdges(:)'
            ends = s.edges(ee,:);
            score = 0;
            for jj = unresolved(:)'
                inc = s.incidents(jj);
                if any(ends == inc.node)
                    age = s.time - inc.created;
                    statusBonus = 0;
                    if strcmp(inc.status, 'waiting') || ...
                            strcmp(inc.status, 'assigned')
                        statusBonus = 50;
                    elseif strcmp(inc.status, 'onScene') || ...
                            strcmp(inc.status, 'transporting')
                        statusBonus = 20;
                    end
                    incidentScore = 1000 ...
                        + 100 * inc.severity ...
                        + age ...
                        + statusBonus;
                    score = max(score, incidentScore);
                end
            end
            % Prefer central roads when priorities are otherwise similar.
            mid = (s.coords(ends(1),:) + s.coords(ends(2),:)) / 2;
            centre = mean(s.coords, 1);
            score = score - 0.01 * sum((mid - centre).^2);
            if score > bestScore
                bestScore = score;
                eBest = ee;
            end
        end
    end

    function txt = repairPriorityLabel(s, edgeId)
        ends = s.edges(edgeId,:);
        for jj = 1:numel(s.incidents)
            inc = s.incidents(jj);
            if ~strcmp(inc.status, 'resolved') && ...
                    any(ends == inc.node)
                txt = sprintf(' (priority: incident I%d nearby)', inc.id);
                return;
            end
        end
        txt = '';
    end

    function showRoadInfo(edgeId)
        if edgeId < 1 || edgeId > size(S.edges,1)
            return;
        end
        % Road endpoints.
        ends = S.edges(edgeId,:);
        nodeA = ends(1);
        nodeB = ends(2);
        pA = S.coords(nodeA,:);
        pB = S.coords(nodeB,:);
        % Road state and estimated travel cost.
        if S.closed(edgeId)
            roadStatus = 'BLOCKED';
        else
            roadStatus = 'OPEN';
        end
        congestion = S.congestion(edgeId);
        travelTime = edgeTime(S,edgeId);
        % Find any repair crew currently assigned to this road.
        crewIndex = find(arrayfun(@(c) ...
            c.active && c.edge == edgeId, S.crews),1);
        if isempty(crewIndex)
            crewText = 'No repair crew assigned';
            remainingText = 'N/A';
        else
            crew = S.crews(crewIndex);
            crewText = sprintf('Repair crew %d',crew.id);
            remainingText = sprintf('%d ticks',crew.left);
        end
        % Identify unresolved incidents at either endpoint, plus
        % incidents whose currently assigned ambulance route uses this road.
        affected = {};
        for ii = 1:numel(S.incidents)
            inc = S.incidents(ii);
            if strcmp(inc.status,'resolved')
                continue;
            end
            isAffected = any(ends == inc.node);
            if ~isAffected && inc.assigned > 0
                aa = find([S.ambulances.id] == inc.assigned,1);
                if ~isempty(aa)
                    route = S.ambulances(aa).route;
                    for k = 1:numel(route)-1
                        if edgeIndex(S.edges,route(k),route(k+1)) == edgeId
                            isAffected = true;
                            break;
                        end
                    end
                end
            end
            if isAffected
                affected{end+1} = sprintf('I%d (%s)', ...
                    inc.id,inc.status); %#ok<AGROW>
            end
        end
        if isempty(affected)
            affectedText = 'None currently identified';
        else
            affectedText = strjoin(affected,', ');
        end
        % Display a road-information dialog.
        details = {
            sprintf('Road ID: R%d',edgeId)
            sprintf('Status: %s',roadStatus)
            sprintf('Endpoint A: node %d (%.0f, %.0f)', ...
                nodeA,pA(1),pA(2))
            sprintf('Endpoint B: node %d (%.0f, %.0f)', ...
                nodeB,pB(1),pB(2))
            sprintf('Congestion factor: %.2f',congestion)
            sprintf('Estimated travel time: %d ticks',travelTime)
            sprintf('Repair assignment: %s',crewText)
            sprintf('Repair time remaining: %s',remainingText)
            sprintf('Affected incidents: %s',affectedText)
        };
        msgbox(details,sprintf('CityMind | Road R%d',edgeId),'help');
    end

    function rerouteAmbulancesAfterRoadChange()
        for aa = 1:numel(S.ambulances)
            A = S.ambulances(aa);
            % Only ambulances currently travelling need route optimisation.
            if ~any(strcmp(A.status, {'toIncident','toHospital'}))
                continue;
            end
            % Do not interrupt an ambulance that is currently traversing
            % an edge. Reconsider its route at the next node instead.
            if A.edgeRemaining > 0
                continue;
            end
            % Determine the current destination.
            if strcmp(A.status, 'toIncident')
                targetNode = incidentNode(A.target);
            else
                targetNode = A.hospital;
            end
            if targetNode < 1 || targetNode > size(S.coords,1)
                continue;
            end
            % Calculate the best route using the updated road network.
            newRoute = shortestPath(S, A.node, targetNode);
            if isempty(newRoute)
                continue;
            end
            newCost = routeCost(S, newRoute);
            % Calculate the cost of the remaining existing route.
            oldRoute = A.route(A.routeIndex:end);
            oldCost = routeCost(S, oldRoute);
            % Change routes only if the existing route is invalid or
            % the new route is strictly cheaper.
            if ~isfinite(oldCost) || newCost < oldCost
                A.route = newRoute;
                A.routeIndex = 1;
                A.edgeRemaining = 0;
                S.ambulances(aa) = A;
                addLog(sprintf( ...
                    'A%d rerouted after road reopening; new cost %.1f.', ...
                    A.id, newCost));
            end
        end
    end

    function n=incidentNode(id)
        ii=find([S.incidents.id]==id,1); if isempty(ii), n=1; else, n=S.incidents(ii).node; end
    end

    function S2 = dispatchWaiting(S1, policy)
        S2 = S1;
        waiting = find(strcmp({S2.incidents.status}, 'waiting'));
        available = find(strcmp({S2.ambulances.status}, 'available'));
        if isempty(waiting) || isempty(available)
            return;
        end
        % ============================================================
        % BASELINE STRATEGY: greedy nearest/shortest assignment
        % ============================================================
        if policy == 1
            for ii = waiting
                available = find(strcmp({S2.ambulances.status}, 'available'));
                if isempty(available)
                    break;
                end
                best = 0;
                bestRoute = [];
                bestScore = inf;
                for aa = available
                    p = shortestPath(S2, ...
                        S2.ambulances(aa).node, S2.incidents(ii).node);
                    if isempty(p)
                        continue;
                    end
                    cost = routeCost(S2, p);
                    score = numel(p) - 1 + 0.001 * cost;
                    if score < bestScore
                        best = aa;
                        bestRoute = p;
                        bestScore = score;
                    end
                end
                if best > 0
                    S2.ambulances(best).status = 'toIncident';
                    S2.ambulances(best).target = S2.incidents(ii).id;
                    S2.ambulances(best).route = bestRoute;
                    S2.ambulances(best).routeIndex = 1;
                    S2.ambulances(best).edgeRemaining = 0;
                    S2.ambulances(best).previousLeg = 'toIncident';
                    S2.incidents(ii).status = 'assigned';
                    S2.incidents(ii).assigned = S2.ambulances(best).id;
                    addLog(sprintf('BASELINE: A%d dispatched to I%d.', ...
                        S2.ambulances(best).id, S2.incidents(ii).id));
                end
            end
            return;
        end
        % ============================================================
        % IMPROVED STRATEGY: global ambulance-to-incident assignment
        % ============================================================
        % Give severe and older incidents higher priority.
        priority = zeros(numel(waiting), 1);
        for k = 1:numel(waiting)
            inc = S2.incidents(waiting(k));
            age = S2.time - inc.created;
            priority(k) = 10 * inc.severity + 0.04 * age;
        end
        % Consider higher-priority incidents first.
        [~, order] = sort(priority, 'descend');
        waiting = waiting(order);
        % Compute every available ambulance's route to every incident.
        numWaiting = numel(waiting);
        numAvailable = numel(available);
        costs = inf(numWaiting, numAvailable);
        routes = cell(numWaiting, numAvailable);
        for i = 1:numWaiting
            for j = 1:numAvailable
                p = shortestPath(S2, ...
                    S2.ambulances(available(j)).node, ...
                    S2.incidents(waiting(i)).node);
                if ~isempty(p)
                    costs(i,j) = routeCost(S2, p);
                    routes{i,j} = p;
                end
            end
        end
        % Exclude incidents that no available ambulance can reach.
        reachable = any(isfinite(costs), 2);
        waiting = waiting(reachable);
        costs = costs(reachable,:);
        routes = routes(reachable,:);
        if isempty(waiting)
            return;
        end
        % Start with the highest-priority incidents, up to the number
        % of available ambulances. Reduce the batch if no complete
        % feasible assignment exists for that batch.
        batchSize = min(numel(waiting), numAvailable);
        assignment = [];
        while batchSize > 0
            candidateCosts = costs(1:batchSize,:);
            candidateAssignment = optimalAssignment(candidateCosts);
            if ~isempty(candidateAssignment)
                assignment = candidateAssignment;
                break;
            end
            batchSize = batchSize - 1;
        end
        if isempty(assignment)
            addLog('No feasible ambulance assignment found.');
            return;
        end
        % Apply the complete assignment only after it has been computed.
        % Each selected incident receives a different ambulance.
        for i = 1:batchSize
            incidentIndex = waiting(i);
            ambulanceIndex = available(assignment(i));
            p = routes{i, assignment(i)};
            S2.ambulances(ambulanceIndex).status = 'toIncident';
            S2.ambulances(ambulanceIndex).target = ...
                S2.incidents(incidentIndex).id;
            S2.ambulances(ambulanceIndex).route = p;
            S2.ambulances(ambulanceIndex).routeIndex = 1;
            S2.ambulances(ambulanceIndex).edgeRemaining = 0;
            S2.ambulances(ambulanceIndex).previousLeg = 'toIncident';
            S2.incidents(incidentIndex).status = 'assigned';
            S2.incidents(incidentIndex).assigned = ...
                S2.ambulances(ambulanceIndex).id;
            addLog(sprintf( ...
                'GLOBAL: A%d dispatched to I%d (route cost %.1f).', ...
                S2.ambulances(ambulanceIndex).id, ...
                S2.incidents(incidentIndex).id, ...
                costs(i, assignment(i))));
        end
    end

    function A=releaseAmb(A)
        A.status='available'; A.target=0; A.route=A.node; A.routeIndex=1;
        A.edgeRemaining=0; A.sceneLeft=0; A.hospital=0; A.previousLeg='';
    end

    function [h,p]=nearestHospital(s,start)
        h=[]; p=[]; best=inf;
        for k=1:numel(s.hospitals)
            candidate=s.hospitals(k); route=shortestPath(s,start,candidate);
            if isempty(route), continue; end
            cost=routeCost(s,route);
            if cost<best, best=cost; h=candidate; p=route; end
        end
    end

    function drawAll()
        if ~ishandle(fig), return; end
        cla(ax); hold(ax,'on');
        for e=1:size(S.edges,1)
            u=S.edges(e,1); v=S.edges(e,2); p1=S.coords(u,:); p2=S.coords(v,:);
            if S.closed(e), col=[.95 .23 .22]; lw=3;
            else, q=min(1,S.congestion(e)/1.2); col=[.20+.48*q .58-.24*q .83-.45*q]; lw=1.2+.8*q; end
            plot(ax,[p1(1) p2(1)],[p1(2) p2(2)],'-','Color',col,'LineWidth',lw);
            % Make every road clickable and identify important roads visually.
            roadHandle = plot(ax,[p1(1) p2(1)],[p1(2) p2(2)], ...
                '-','Color',col,'LineWidth',lw, ...
                'ButtonDownFcn',@(~,~)showRoadInfo(e), ...
                'HitTest','on');
            % Label blocked roads and roads currently assigned for repair.
            if S.closed(e) || S.repairAssigned(e)
                mid = (p1+p2)/2;
                text(ax,mid(1),mid(2),sprintf('R%d',e), ...
                    'Color',[1 1 1], ...
                    'FontSize',8, ...
                    'FontWeight','bold', ...
                    'BackgroundColor',[.12 .14 .18], ...
                    'HorizontalAlignment','center', ...
                    'HitTest','off');
            end
        end
        plot(ax,S.coords(:,1),S.coords(:,2),'.','Color',[.68 .75 .84],'MarkerSize',8);
        for a=1:numel(S.ambulances)
            A=S.ambulances(a);
            if any(strcmp(A.status,{'toIncident','toHospital'})) && A.routeIndex<numel(A.route)
                p=A.route(A.routeIndex:end);
                if numel(p)>1, plot(ax,S.coords(p,1),S.coords(p,2),'--','Color',[.22 .95 .78],'LineWidth',1.8); end
            end
        end
        powered=find(S.powerNode & S.signalUp); down=find(S.powerNode & ~S.signalUp);
        if ~isempty(powered), plot(ax,S.coords(powered,1),S.coords(powered,2),'o','MarkerSize',6,...
                'MarkerFaceColor',[.7 .42 .96],'MarkerEdgeColor','w'); end
        if ~isempty(down)
            plot(ax,S.coords(down,1),S.coords(down,2),'x', ...
                'MarkerSize',11, ...
                'LineWidth',2.5, ...
                'Color',[0.75 0.25 1]);
        end
        for i=1:numel(S.incidents)
            I=S.incidents(i); if strcmp(I.status,'resolved'), continue; end
            p=S.coords(I.node,:); col=[1 .83 .15];
            if strcmp(I.status,'onScene'), col=[1 .48 .12]; elseif strcmp(I.status,'transporting'), col=[1 .58 .2]; end
            plot(ax,p(1),p(2),'p','MarkerSize',13,'MarkerFaceColor',col,'MarkerEdgeColor',[.1 .1 .1]);
            text(ax,p(1)+.10,p(2)+.12,sprintf('I%d',I.id),'Color',[1 .91 .54],'FontSize',8,'FontWeight','bold');
        end
        % Draw ambulance markers before hospitals so hospitals remain visible.
        % Draw ambulances before hospitals.
        % Separate ambulances sharing a node without changing their real positions.
        for a = 1:numel(S.ambulances)
            A = S.ambulances(a);
            p = S.coords(A.node,:);
            sameNode = find(arrayfun(@(x) x.node == A.node, S.ambulances));
            position = find(sameNode == a, 1);
            if numel(sameNode) > 1
                angle = 2*pi*(position-1)/numel(sameNode);
                p = p + 0.18*[cos(angle), sin(angle)];
            elseif strcmp(A.status, 'available') && ismember(A.node, S.hospitals)
                p = p + [0.18, -0.18];
            end
            if strcmp(A.status, 'stranded')
                col = [1 0.18 0.18];
            elseif strcmp(A.status, 'onScene')
                col = [1 0.58 0.10];
            else
                col = [0.15 0.98 0.52];
            end
            plot(ax, p(1), p(2), 'o', ...
                'MarkerSize', 10, ...
                'MarkerFaceColor', col, ...
                'MarkerEdgeColor', [0.02 0.06 0.04]);
            labelPosition = p + [0.10, -0.20];
            text(ax, labelPosition(1), labelPosition(2), ...
                sprintf('A%d', A.id), ...
                'Color', [0.70 1 0.80], ...
                'FontSize', 8, ...
                'FontWeight', 'bold', ...
                'BackgroundColor', [0.075 0.09 0.125]);
        end
        for h=1:numel(S.hospitals)
            node=S.hospitals(h); p=S.coords(node,:);
            plot(ax,p(1),p(2),'s','MarkerSize',17,'MarkerFaceColor','w','MarkerEdgeColor',[.12 .18 .25],'LineWidth',2);
            plot(ax,p(1),p(2),'h','MarkerSize',9,'MarkerFaceColor',[.88 .20 .25],'MarkerEdgeColor',[.88 .20 .25]);
            text(ax, p(1)+0.12, p(2)+0.22, sprintf('H%d', h), ...
                'Color', [1 1 1], ...
                'FontSize', 9, ...
                'FontWeight', 'bold', ...
                'BackgroundColor', [0.075 0.09 0.125]);
        end
        title(ax,sprintf('CITYMIND | %s | TICK %d',upper(S.scenario),S.time),'Color',[.96 .98 1],'FontSize',14,'FontWeight','bold');
        xlabel(ax,'City grid X'); ylabel(ax,'City grid Y'); xlim(ax,[.4 cfg.cols+.8]); ylim(ax,[.4 cfg.rows+.8]);
        grid(ax,'on');
        ax.GridColor=[.20 .24 .30];
        % Keep the city grid within its intended coordinate range.
        xlim(ax,[0.4 cfg.cols+0.8]);
        ylim(ax,[0.4 cfg.rows+0.8]);
        axis(ax,'equal');
        % Restore the intended plotting area after the legend is created.
        set(ax,'Units','normalized', ...
            'Position',[.035 .19 .59 .74]);
        % Graphical legend: use the same marker shapes and colours as the map.
        hOpen = plot(ax,NaN,NaN,'-','Color',[.35 .62 .82],'LineWidth',2);
        hBlocked = plot(ax,NaN,NaN,'-','Color',[.95 .23 .22],'LineWidth',3);
        hAmb = plot(ax,NaN,NaN,'o','MarkerSize',8, ...
            'MarkerFaceColor',[.15 .98 .52],'MarkerEdgeColor',[.02 .06 .04]);
        hIncident = plot(ax,NaN,NaN,'p','MarkerSize',10, ...
            'MarkerFaceColor',[1 .83 .15],'MarkerEdgeColor',[.1 .1 .1]);
        hHospital = plot(ax,NaN,NaN,'s','MarkerSize',10, ...
            'MarkerFaceColor','w','MarkerEdgeColor',[.12 .18 .25]);
        hAssessment = plot(ax,nan,nan,'o', 'MarkerSize',9, ...
            'MarkerFaceColor',[1 0.55 0.10], 'MarkerEdgeColor',[1 0.55 0.10]);
        hSignalOff = plot(ax,NaN,NaN,'x', ...
            'MarkerSize',11, ...
            'LineWidth',2.5, ...
            'Color',[0.75 0.25 1]);
        hSignalOn = plot(ax,NaN,NaN,'o','MarkerSize',7, ...
            'MarkerFaceColor',[.7 .42 .96],'MarkerEdgeColor','w');
        hRoute = plot(ax,NaN,NaN,'--','Color',[.22 .95 .78],'LineWidth',2);
        lgd = legend(ax, ...
            [hOpen,hBlocked,hAmb,hIncident,hHospital,hAssessment,hSignalOn,hSignalOff,hRoute], ...
            {'Open road','Blocked road','Ambulance','Incident', ...
            'Hospital','Scene Assessment','Signal online','Signal offline','Ambulance route'}, ...
            'Location','none','NumColumns',5,'FontSize',8);
        set(lgd, ...
            'Units','normalized', ...
            'Position',[0.08 0.025 0.53 0.09], ...
            'TextColor',[.9 .93 .98], ...
            'Color',[.11 .13 .18], ...
            'EdgeColor',[.3 .35 .43]);
        set(ax,'Color',[.075 .09 .125],'XColor',[.85 .89 .95],'YColor',[.85 .89 .95]); hold(ax,'off');
    end

    function updateMetrics()
        active=sum(~strcmp({S.incidents.status},'resolved')); waiting=sum(strcmp({S.incidents.status},'waiting'));
        toHosp=sum(strcmp({S.ambulances.status},'toHospital')); stranded=sum(strcmp({S.ambulances.status},'stranded'));
        if isempty(S.response), medR=NaN; else, medR=median(S.response); end
        if isempty(S.transport), medT=NaN; else, medT=median(S.transport); end
        if isnan(medR), rs='n/a'; else, rs=sprintf('%.1f ticks',medR); end
        if isnan(medT), ts='n/a'; else, ts=sprintf('%.1f ticks',medT); end
        set(metrics,'String',sprintf(['SIM TIME %3d / %d\nINCIDENTS ACTIVE %3d (waiting %d)\n' ...
            'INCIDENTS RESOLVED %3d\nMEDIAN RESPONSE %s\nMEDIAN TRANSPORT %s\n' ...
            'BLOCKED ROADS %3d\nSIGNALS OFFLINE %3d\nAMBULANCES TO HOSP %3d\nSTRANDED VEHICLES %3d'],...
            S.time,cfg.maxTicks,active,waiting,S.resolved,rs,ts,sum(S.closed),sum(~S.signalUp),toHosp,stranded));
        cla(axM);
        if numel(historyTime)>1
            plot(axM,historyTime,historyResolved,'LineWidth',1.8,'Color',[.25 .85 .58]); hold(axM,'on');
            plot(axM,historyTime,historyActive,'LineWidth',1.5,'Color',[1 .70 .22]); hold(axM,'off');
            legend(axM,{'Resolved','Active'},'TextColor',[.9 .93 .98],'Color',[.11 .13 .18],...
                'Location','northwest','FontSize',8);
        end
        title(axM,'Incident progress','Color',[.93 .96 1],'FontSize',10);
        xlabel(axM,'Tick'); ylabel(axM,'Incidents'); grid(axM,'on');
        set(axM,'Color',[.11 .13 .18],'XColor',[.82 .86 .92],'YColor',[.82 .86 .92]);
    end

    function addLog(msg)
        if ~ishandle(logBox), return; end
        old=get(logBox,'String'); if ischar(old), old=cellstr(old); end
        old{end+1}=sprintf('[%03d] %s',S.time,msg);
        if numel(old)>cfg.logLines, old=old(end-cfg.logLines+1:end); end
        set(logBox,'String',old,'Value',numel(old));
    end
end

function assignment = optimalAssignment(costs)
% Find the minimum-total-cost assignment of incidents to distinct
% ambulances using dynamic programming over ambulance bitmasks.
%
% costs(i,j) = estimated travel time for ambulance j to incident i.
% Returns assignment(i) = ambulance-column index for incident i.
% Returns [] if a complete feasible assignment does not exist.
[n, m] = size(costs);
assignment = [];
if n == 0
    assignment = zeros(0, 1);
    return;
end
if n > m
    return;
end
numMasks = 2^m;
% dp(i+1, mask+1) is the minimum cost of assigning the first
% i incidents using exactly the ambulances represented by mask.
dp = inf(n + 1, numMasks);
parentMask = -ones(n + 1, numMasks);
parentAmb = zeros(n + 1, numMasks);
% No incidents assigned and no ambulances used.
dp(1, 1) = 0;
for i = 1:n
    for mask = 0:numMasks-1
        previousCost = dp(i, mask + 1);
        if ~isfinite(previousCost)
            continue;
        end
        for a = 1:m
            bit = bitshift(1, a - 1);
            % An ambulance can be assigned only once.
            if bitand(mask, bit) ~= 0
                continue;
            end
            if ~isfinite(costs(i, a))
                continue;
            end
            newMask = bitor(mask, bit);
            newCost = previousCost + costs(i, a);
            if newCost < dp(i + 1, newMask + 1)
                dp(i + 1, newMask + 1) = newCost;
                parentMask(i + 1, newMask + 1) = mask;
                parentAmb(i + 1, newMask + 1) = a;
            end
        end
    end
end
% Find the least-cost state using exactly n distinct ambulances.
bestCost = inf;
bestMask = -1;
for mask = 0:numMasks-1
    if sum(bitget(mask, 1:m)) ~= n
        continue;
    end
    if dp(n + 1, mask + 1) < bestCost
        bestCost = dp(n + 1, mask + 1);
        bestMask = mask;
    end
end
if bestMask < 0
    return;
end
% Reconstruct the chosen ambulance for each incident.
assignment = zeros(n, 1);
mask = bestMask;
for i = n:-1:1
    a = parentAmb(i + 1, mask + 1);
    if a == 0
        assignment = [];
        return;
    end
    assignment(i) = a;
    mask = parentMask(i + 1, mask + 1);
end
end

function S=makeCity(cfg)
rng(cfg.seed); [X,Y]=meshgrid(1:cfg.cols,1:cfg.rows); coords=[X(:),Y(:)];
edges=zeros(0,2);
for r=1:cfg.rows
    for c=1:cfg.cols
        u=sub2ind([cfg.rows cfg.cols],r,c);
        if c<cfg.cols, edges(end+1,:)=[u sub2ind([cfg.rows cfg.cols],r,c+1)]; end %#ok<AGROW>
        if r<cfg.rows, edges(end+1,:)=[u sub2ind([cfg.rows cfg.cols],r+1,c)]; end %#ok<AGROW>
    end
end
m=size(edges,1); n=size(coords,1);
S.time=0; S.coords=coords; S.edges=edges; S.baseTime=randi([1 3],m,1);
S.trafficDemand=rand(m,1)*2.5; S.edgeLoad=zeros(m,1); S.congestion=zeros(m,1);
S.closed=false(m,1); S.repairAssigned=false(m,1);
S.powerNode=false(n,1); S.powerNode(unique(round(linspace(1,n,max(5,round(n*.1))))))=true;
S.signalUp=true(n,1);
% Signal restoration timers, measured in simulation ticks.
% Zero means no repair is currently pending.
S.signalRepairLeft = zeros(n,1);
S.hospitals=unique([sub2ind([cfg.rows cfg.cols],2,2);sub2ind([cfg.rows cfg.cols],cfg.rows-1,cfg.cols-1);...
    sub2ind([cfg.rows cfg.cols],ceil(cfg.rows/2),ceil(cfg.cols/2))]);
amb=struct('id',0,'node',1,'status','available','target',0,'route',1,'routeIndex',1,...
    'edgeRemaining',0,'sceneLeft',0,'hospital',0,'previousLeg','');
S.ambulances=repmat(amb,cfg.nAmb,1);
for k=1:cfg.nAmb
    S.ambulances(k).id=k; S.ambulances(k).node=S.hospitals(mod(k-1,numel(S.hospitals))+1);
    S.ambulances(k).route=S.ambulances(k).node;
end
inc=struct('id',0,'node',1,'severity',1,'created',0,'status','waiting','assigned',0,...
    'sceneArrival',NaN,'resolvedTime',NaN,'responseTime',NaN);
S.incidents=repmat(inc,0,1); S.nextId=1;
crew=struct('id',0,'edge',0,'left',0,'active',false); S.crews=repmat(crew,cfg.nCrews,1);
for k=1:cfg.nCrews, S.crews(k).id=k; end
S.resolved=0; S.response=[]; S.transport=[]; S.scenario='No disaster'; S.disasterActive=false;
end

function I=newIncident(id,node,severity,t)
I=struct('id',id,'node',node,'severity',severity,'created',t,'status','waiting','assigned',0,...
    'sceneArrival',NaN,'resolvedTime',NaN,'responseTime',NaN);
end

function S=applyFlood(S,fraction)
m=size(S.edges,1); count=min(m,max(2,round(m*fraction)));
mid=(S.coords(S.edges(:,1),:)+S.coords(S.edges(:,2),:))/2;
centre=mean(S.coords,1); d=sum((mid-centre).^2,2); [~,ord]=sort(d,'ascend');
pool=ord(1:min(m,max(count,round(1.5*count)))); S.closed(pool(randperm(numel(pool),count)))=true;
S.disasterActive=true;
end

function S = applyPower(S)
nodes = find(S.powerNode);
if isempty(nodes)
    return;
end
count = max(1, ceil(0.65 * numel(nodes)));
count = min(count, numel(nodes));
failedNodes = nodes(randperm(numel(nodes), count));
S.signalUp(failedNodes) = false;
% Give every failed signal a restoration delay.
S.signalRepairLeft(failedNodes) = randi([15 30], ...
    numel(failedNodes), 1);
S.disasterActive = true;
end

function t=edgeTime(S,e)
t=max(1,ceil(S.baseTime(e)*(1+S.congestion(e))));
nodes=S.edges(e,:);
if any(~S.signalUp(nodes) & S.powerNode(nodes)), t=t+2; end
end

function p=shortestPath(S,startNode,goalNode)
n=size(S.coords,1); if startNode==goalNode, p=startNode; return; end
d=inf(n,1); prev=zeros(n,1); visited=false(n,1); d(startNode)=0;
while true
    cand=d; cand(visited)=inf; [best,u]=min(cand);
    if isinf(best), break; end
    if u==goalNode, break; end
    visited(u)=true; es=find(S.edges(:,1)==u | S.edges(:,2)==u);
    for k=1:numel(es)
        e=es(k); if S.closed(e), continue; end
        if S.edges(e,1)==u, v=S.edges(e,2); else, v=S.edges(e,1); end
        if visited(v), continue; end
        alt=d(u)+edgeTime(S,e);
        if alt<d(v), d(v)=alt; prev(v)=u; end
    end
end
if ~isfinite(d(goalNode)), p=[]; return; end
p=goalNode;
while p(1)~=startNode
    q=prev(p(1)); if q==0, p=[]; return; end
    p=[q p]; %#ok<AGROW>
end
end

function c=routeCost(S,p)
c=0;
for k=1:numel(p)-1
    e=edgeIndex(S.edges,p(k),p(k+1));
    if e==0 || S.closed(e), c=inf; return; end
    c=c+edgeTime(S,e);
end
end

function e=edgeIndex(edges,a,b)
e=find((edges(:,1)==a & edges(:,2)==b)|(edges(:,1)==b & edges(:,2)==a),1);
if isempty(e), e=0; end
end

function h=nearestHospitalNumber(S,node)
h=find(S.hospitals==node,1); if isempty(h), h=0; end
end

function h=label(parent,pos,txt)
h=uicontrol(parent,'Style','text','Units','normalized','Position',pos,'String',txt,...
    'BackgroundColor',get(parent,'BackgroundColor'),'ForegroundColor',[.86 .90 .97],...
    'HorizontalAlignment','left','FontSize',9,'FontWeight','bold');
end

function h=button(parent,pos,txt,col,callback)
h=uicontrol(parent,'Style','pushbutton','Units','normalized','Position',pos,'String',txt,...
    'Callback',callback,'BackgroundColor',col,'ForegroundColor',[1 1 1],...
    'FontSize',10,'FontWeight','bold');
end
