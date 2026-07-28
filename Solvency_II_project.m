clear all
clc
close all

F0=100000;
E0=0.8*F0;
P0=0.2*F0;
sigma_eq=0.2;
sigma_pr=0.1;
rho=0;
Cov_function=[sigma_eq^2 2*rho*sigma_eq*sigma_pr; 2*rho*sigma_eq*sigma_pr sigma_pr^2];
T = 50;
RD=0.022;
COMM=0.014;
expenses_base= 50;
inflation_rate=0.02;

% RISK FREE RATE (BASE, UP, DOWN)
RFR_spot_table=xlsread('EIOPA_RFR_20240331_Term_Structures.xlsx',3);
RFR_spot_vector=RFR_spot_table(8:58,18);

RFR_spot_table_UP=xlsread('EIOPA_RFR_20240331_Term_Structures.xlsx',5);
RFR_spot_vector_UP=RFR_spot_table_UP(8:58,18);

RFR_spot_table_DOWN=xlsread('EIOPA_RFR_20240331_Term_Structures.xlsx',6);
RFR_spot_vector_DOWN=RFR_spot_table_DOWN(8:58,18);

% LIFETABLE
Life_table_read=xlsread('Life tables of the resident population.xlsx');
Life_table=Life_table_read(61:end, 4);
Total_Life_table=Life_table_read(3:end, 4);

% DISCOUNT FACTOR SPOT
% 
% BASE CASE
%
% DF_spot=exp^-RFR_spot_vector.*[1:50];

for t=1:T+1
   DF_spot(t)=exp(-RFR_spot_vector(t).*t); 
end
% calcolare discount factor forward
for t=1:T
    DF_forward(t)=DF_spot(t+1)/DF_spot(t);
end
% calcolo tasso forward
% for t=1:T
%     RFR_fwd_vector(t)=(1./DF_forward(t))^(1./t);
% end
for t=1:T
     RFR_fwd_vector(t)=-log(DF_forward(t));
 end

% UP CASE
for t=1:T+1
   DF_spot_UP(t)=exp(-RFR_spot_vector_UP(t).*t);
end
% calcolare discount factor forward
for t=1:T
    DF_forward_UP(t)=DF_spot_UP(t+1)/DF_spot_UP(t);
end
% calcolo tasso forward
% for t=1:T
%     RFR_fwd_vector_UP(t)=(1./DF_forward_UP(t))^(1./t)-1;
% end
for t=1:T
    RFR_fwd_vector_UP(t)=-log(DF_forward_UP(t));
end

% DOWN CASE
for t=1:T+1
   DF_spot_DOWN(t)=exp(-RFR_spot_vector_DOWN(t).*t);
end
% calcolare discount factor forward
for t=1:T
    DF_forward_DOWN(t)=DF_spot_DOWN(t+1)/DF_spot_DOWN(t);
end
% calcolo tasso forward
% for t=1:T
%     RFR_fwd_vector_DOWN(t)=(1./DF_forward_DOWN(t))^(1./t)-1;
% end
for t=1:T
    RFR_fwd_vector_DOWN(t)=-log(DF_forward_DOWN(t));
end
RFR_fwd_vector=[RFR_spot_vector(1) RFR_fwd_vector];
RFR_fwd_vector_UP=[RFR_spot_vector_UP(1) RFR_fwd_vector_UP];
RFR_fwd_vector_DOWN=[RFR_spot_vector_DOWN(1) RFR_fwd_vector_DOWN];

LT=ones(1,T).*0.15;
qx=Life_table(1:T)'/1000;

% CALCOLO DI F(t)

delta_t=1; % 1 year time step

Nx=1e6; %Number of simulation

E = GBM(E0, RFR_fwd_vector, sigma_eq, delta_t, Nx, RD, T); %equity

P = GBM(P0, RFR_fwd_vector, sigma_pr, delta_t, Nx, RD, T); %property

F = E + P; 


% FUNZIONE CALCOLO LIABILITIES

%% BASE CASE

[liabilities_interest, M_duration, death_BEL, lapse_BEL, commission_BEL, expenses_BEL]=Liabilities_Computation(T, RFR_fwd_vector,E0, P0, delta_t, Nx, RD, COMM, expenses_base, inflation_rate, qx, LT, DF_spot);

BOF=F0-liabilities_interest;

% Market Interest Risk
 %% UP case
[liabilities_interest_up, M_duration_UP, death_BEL_UP, lapse_BEL_UP, commission_BEL_UP, expenses_BEL_UP]=Liabilities_Computation(T, RFR_fwd_vector_UP, E0, P0, delta_t, Nx, RD, COMM, expenses_base, inflation_rate, qx, LT, DF_spot_UP);

BOF_Interest_UP=F0-liabilities_interest_up;

Delta_BOF_Interest_UP=max(0, BOF-BOF_Interest_UP);

%% Down case
[liabilities_interest_down, M_duration_DOWN, death_BEL_DOWN, lapse_BEL_DOWN, commission_BEL_DOWN, expenses_BEL_DOWN]=Liabilities_Computation(T, RFR_fwd_vector_DOWN, E0, P0, delta_t, Nx, RD, COMM, expenses_base, inflation_rate, qx, LT, DF_spot_DOWN);

BOF_Interest_DOWN=F0-liabilities_interest_down;

Delta_BOF_Interest_DOWN=max(0, BOF-BOF_Interest_DOWN);


%% Market equity risk
E0_equity=(1-0.39)*E0;

[liabilities_equity, M_duration, death_BEL_equity, lapse_BEL_equity, commission_BEL_equity, expenses_BEL_equity]=Liabilities_Computation(T, RFR_fwd_vector, E0_equity, P0, delta_t, Nx, RD, COMM, expenses_base, inflation_rate, qx, LT, DF_spot);

BOF_equity=(E0_equity+P0)-liabilities_equity;

Delta_BOF_equity=max(0, BOF-BOF_equity);

%% Market property risk
P0_property=(1-0.25)*P0;

[liabilities_property, M_duration, death_BEL_property, lapse_BEL_property, commission_BEL_property, expenses_BEL_property]=Liabilities_Computation(T, RFR_fwd_vector, E0, P0_property, delta_t, Nx, RD, COMM, expenses_base, inflation_rate, qx, LT,DF_spot);

BOF_property=(E0+P0_property)-liabilities_property;

Delta_BOF_property=max(0, BOF-BOF_property);


%% Life mortality
qx_mortality=qx.*1.15;

[liabilities_mortality, M_duration, death_BEL_mortality, lapse_BEL_mortality, commission_BEL_mortality, expenses_BEL_mortality]=Liabilities_Computation(T, RFR_fwd_vector, E0, P0, delta_t, Nx, RD, COMM, expenses_base, inflation_rate, qx_mortality,LT, DF_spot);

BOF_mortality=F0-liabilities_mortality;

Delta_BOF_mortality=max(0, BOF-BOF_mortality);

%% Life lapse UP
LT_lUP=min(1.5*LT,1);

% p_lUP(1)=1;
% for i=2:T+1
%     p_lUP(i)=(1-LT_lUP)^(i-1); %probabilità che non esco dal contratto fino all'anno i
% end
% p_lUP(end)=1;
[liabilities_lapse_UP, M_duration_lapse_UP, death_BEL_lapse_UP, lapse_BEL_lapse_UP, commission_BEL_lapse_UP, expenses_BEL_lapse_UP]=Liabilities_Computation(T, RFR_fwd_vector, E0, P0, delta_t, Nx, RD, COMM, expenses_base, inflation_rate, qx, LT_lUP, DF_spot);

BOF_lapse_UP=F0-liabilities_lapse_UP;

Delta_BOF_lapse_UP=max(0, BOF-BOF_lapse_UP);

%% Life lapse DOWN
LT_lDOWN=max(0.5*LT,LT-0.2);

% p_lDOWN(1)=1;
% for i=2:T+1
%     p_lDOWN(i)=(1-LT_lDOWN)^(i-1); %probabilità che non esco dal contratto fino all'anno i
% end
% p_lDOWN(end)=1;
[liabilities_lapse_DOWN, M_duration_lapse_DOWN, death_BEL_lapse_DOWN, lapse_BEL_lapse_DOWN, commission_BEL_lapse_DOWN, expenses_BEL_lapse_DOWN]=Liabilities_Computation(T, RFR_fwd_vector, E0, P0, delta_t, Nx, RD, COMM, expenses_base, inflation_rate, qx, LT_lDOWN, DF_spot);

BOF_lapse_DOWN=F0-liabilities_lapse_DOWN;

Delta_BOF_lapse_DOWN=max(0, BOF-BOF_lapse_DOWN);

%% Life lapse MASS
LT_lMASS=[];
LT_lMASS=LT;
LT_lMASS(1)=LT_lMASS(1)+0.4;

% p_lMASS(1)=1;
% p_lMASS(2)=(1-LT_lMASS);
% for i=3:T+1
%     p_lMASS(i)=(p_lMASS(i-1))*(1-LT); %probabilità che non esco dal contratto fino all'anno i
% end
% p_lMASS(end)=1;

[liabilities_lapse_MASS, M_duration_lapse_MASS, death_BEL_lapse_MASS, lapse_BEL_lapse_MASS, commission_BEL_lapse_MASS, expenses_BEL_lapse_MASS]=Liabilities_Computation(T, RFR_fwd_vector, E0, P0, delta_t, Nx, RD, COMM, expenses_base, inflation_rate, qx, LT_lMASS, DF_spot);

BOF_lapse_MASS=F0-liabilities_lapse_MASS;

Delta_BOF_lapse_MASS=max(0, BOF-BOF_lapse_MASS);

%% Life cat
% q_CAT=[0 0.15+q(2) q(3:end)];
% non_q_CAT=1-q_CAT;
% q_cat=zeros(1,T+1); % T+1=110 nel nostro setting
% q_cat(1)=0;
% %q(2) probabilità di morire tra quando ho 60 anni e appena prima di avere 61 anni
% non_q_cat(1)=1;
% q_cat(2)=(0.0015+Life_table(1)/1000);
% non_q_cat(2)=1-q_cat(2);
% for i=3:T+1
%     aux=1;
%     for j=2:i-1
%     aux=aux*(1-Life_table(j)/1000);
%     end
%     non_q_cat(i)=aux*(1-Life_table(i-1)/1000);  % arrivo a i anni, partendo da 60 anni.
%     q_cat(i)=aux*(Life_table(i-1)/1000);  % arrivo a i-1 anni e muoio entro i anni
% end
qx_cat=qx;
qx_cat(1)=qx(1)+0.0015;

[liabilities_CAT, M_duration_CAT, death_BEL_CAT, lapse_BEL_CAT, commission_BEL_CAT, expenses_BEL_CAT]=Liabilities_Computation(T, RFR_fwd_vector, E0, P0, delta_t, Nx, RD, COMM, expenses_base, inflation_rate, qx_cat, LT, DF_spot);

BOF_CAT=F0-liabilities_CAT;

Delta_BOF_CAT=max(0, BOF-BOF_CAT);

%% Expense
new_inflation=inflation_rate+0.01;
new_expenses=expenses_base*1.1;

[liabilities_EXP, M_duration_EXP, death_BEL_EXP, lapse_BEL_EXP, commission_BEL_EXP, expenses_BEL_EXP]=Liabilities_Computation(T, RFR_fwd_vector, E0, P0, delta_t, Nx, RD, COMM, new_expenses, new_inflation, qx, LT, DF_spot);

BOF_EXP=F0-liabilities_EXP;

Delta_BOF_EXP=max(0, BOF-BOF_EXP);

%% BSCR
% Market
Interest=max(Delta_BOF_Interest_UP, Delta_BOF_Interest_DOWN);
Equity=Delta_BOF_equity;
Property=Delta_BOF_property;
if Delta_BOF_Interest_UP>Delta_BOF_Interest_DOWN
  Corr_mat_Market=[1 0 0; 0 1 0.75; 0 0.75 1];
else
    Corr_mat_Market=[1 0.5 0.5; 0.5 1 0.75; 0.5 0.75 1];
end
SCR_aux=[Interest Equity Property];
SCR_Market=sqrt(SCR_aux*Corr_mat_Market*SCR_aux');
% Life
Mortality=Delta_BOF_mortality;
Lapse=max([Delta_BOF_lapse_UP Delta_BOF_lapse_DOWN Delta_BOF_lapse_MASS]);
Cat=Delta_BOF_CAT;
Expenses=Delta_BOF_EXP;
Corr_mat_Life=[1 0 0.25 0.25; 0 1 0.5 0.25; 0.25 0.5 1 0.25; 0.25 0.25 0.25 1];
SCR_aux2=[ Mortality Lapse Expenses Cat];
SCR_Life=sqrt(SCR_aux2*Corr_mat_Life*SCR_aux2');

% Final Computation
Corr_mat=[1 0.25; 0.25 1];
Final=[SCR_Market SCR_Life];
BSCR=sqrt(Final*Corr_mat*Final')
