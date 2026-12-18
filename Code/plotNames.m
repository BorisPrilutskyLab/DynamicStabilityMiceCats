    % % plot titles
    stit7 = strcat(Mouse,'.Block',num2str(iSuBlock),', Trial=',num2str(iBlock));
    % %PDF names
    PDFileNameHR = strcat(pathFigures,'Limbs_',num2str(Speed),'\FigHR_vCorr.',num2str(TreadMillVCorrection),'_',Mouse,'D',num2str(iDate),'.',Condition,'_b'...
        ,num2str(iBlock),'_',platform,'_',num2str(iSuBlock),'.pdf');
    PDFileNameHL = strcat(pathFigures,'Limbs_',num2str(Speed),'\FigHL_vCorr.',num2str(TreadMillVCorrection),'_',Mouse,'D',num2str(iDate),'.',Condition,'_b'...
        ,num2str(iBlock),'_',platform,'_',num2str(iSuBlock),'.pdf');
    PDFileNameFR = strcat(pathFigures,'Limbs_',num2str(Speed),'\FigFR_vCorr.',num2str(TreadMillVCorrection),'_',Mouse,'D',num2str(iDate),'.',Condition,'_b'...
        ,num2str(iBlock),'_',platform,'_',num2str(iSuBlock),'.pdf');
    PDFileNameFL = strcat(pathFigures,'Limbs_',num2str(Speed),'\FigFL_vCorr.',num2str(TreadMillVCorrection),'_',Mouse,'D',num2str(iDate),'.',Condition,'_b'...
        ,num2str(iBlock),'_',platform,'_',num2str(iSuBlock),'.pdf');

    PDFileNames = cell(1,length(Limbs));
    PDFileNames{ismember(Limbs,'HR')} = PDFileNameHR;
    PDFileNames{ismember(Limbs,'HL')} = PDFileNameHL;
    PDFileNames{ismember(Limbs,'FR')} = PDFileNameFR;
    PDFileNames{ismember(Limbs,'FL')} = PDFileNameFL;


    xMinFrame2Plot = range2(1);
    xMaxFrame2Plot = range2(end);



    % Paper1: Fig7 plots are saved directly in pathFigures (was in its subfolder Fig7_<speed>)
    PDFileName7 = strcat(pathFigures,'Fig7_',Mouse,'D',num2str(iDate),'.',Condition,'_b'...
        ,num2str(iBlock),'_',platform,'_',num2str(iSuBlock),'.pdf');

