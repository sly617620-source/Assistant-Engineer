;;; mvassist.lsp  -  مساعد المهندس
;;; الأوامر: MVASSIST  SMARTVIEW  AUTOVIEW  BATCHINSERT
;;; المستهدف: AutoCAD الكامل على Windows 2018 فأحدث. لم يُختبر داخل AutoCAD بعد.
(vl-load-com)

;; رسالة ثنائية اللغة
(defun mv:msg (ar en) (princ (strcat "\n" ar " | " en)) (princ))

;; تنفيذ آمن: يعيد (T . النتيجة) أو (nil . رسالة الخطأ)
(defun mv:try (fn args / r)
  (setq r (vl-catch-all-apply fn args))
  (if (vl-catch-all-error-p r)
    (cons nil (vl-catch-all-error-message r))
    (cons T r)))

;; فك القيمة إن كانت VARIANT
(defun mv:val (x) (if (= (type x) 'VARIANT) (vlax-variant-value x) x))

;; القيم المسموحة لخاصية ديناميكية كقائمة
(defun mv:allowed (prop / r)
  (setq r (mv:try 'vlax-get (list prop 'AllowedValues)))
  (if (and (car r) (listp (cdr r))) (mapcar 'mv:val (cdr r))))

;; البحث عن قيمة نصية دون حساسية لحالة الأحرف
(defun mv:find-value (wanted values)
  (vl-some '(lambda (v) (if (and (= (type v) 'STR) (= (strcase v) (strcase wanted))) v)) values))

;; 1) GetVisibilityProperty: تعيد كائن خاصية الرؤية أو nil
;;    أولًا بالأسماء المحتملة، ثم بأي خاصية قيمها المسموحة تشمل إحدى الحالات الثلاث
(defun GetVisibilityProperty (obj / r props names pick)
  (setq names '("VISIBILITY" "VISIBILITY1" "VISIBILITY STATE" "VISIBILITYSTATE" "VIEW" "VIEWS" "الرؤية" "العرض"))
  (setq r (mv:try 'vlax-get (list obj 'IsDynamicBlock)))
  (if (and (car r) (member (cdr r) '(-1 :vlax-true)))
    (progn
      (setq r (mv:try 'vlax-invoke (list obj 'GetDynamicBlockProperties)))
      (if (car r)
        (progn
          (setq props (cdr r))
          (setq pick (vl-some '(lambda (p) (if (member (strcase (vla-get-PropertyName p)) names) p)) props))
          (if (not pick)
            (setq pick (vl-some
                         '(lambda (p / vals)
                            (setq vals (mv:allowed p))
                            (if (or (mv:find-value "Plan" vals)
                                    (mv:find-value "Elevation" vals)
                                    (mv:find-value "Section" vals))
                              p))
                         props)))))))
  pick)

;; ضبط حالة الرؤية. تعيد T عند النجاح
(defun mv:set-view (ename state / obj prop match r)
  (setq obj (vlax-ename->vla-object ename)
        prop (GetVisibilityProperty obj))
  (cond
    ((not prop)
     (mv:msg "الكتلة ليست ديناميكية أو لا تملك خاصية رؤية" "Not a dynamic block or no visibility property") nil)
    ((not (setq match (mv:find-value state (mv:allowed prop))))
     (mv:msg (strcat "الحالة غير موجودة: " state) (strcat "State not found: " state)) nil)
    (T
     (setq r (mv:try 'vlax-put-property (list prop 'Value (vlax-make-variant match vlax-vbString))))
     (if (car r)
       T
       (progn (mv:msg "فشل التبديل (قد تكون الطبقة مقفلة)" (strcat "Switch failed: " (cdr r))) nil)))))

;; 2) SmartViewSwitch: تبديل يدوي لكتلة يختارها المستخدم
(defun SmartViewSwitch (/ sel ename state)
  (setq sel (entsel "\nاختر كتلة | Select block: "))
  (cond
    ((not sel) (mv:msg "لم يتم اختيار شيء" "Nothing selected"))
    ((/= (cdr (assoc 0 (entget (setq ename (car sel))))) "INSERT")
     (mv:msg "العنصر ليس كتلة" "Not a block reference"))
    (T
     (initget "Plan Elevation Section")
     (setq state (getkword "\nالحالة | State [Plan/Elevation/Section] <Plan>: "))
     (if (mv:set-view ename (if state state "Plan"))
       (mv:msg "تم التبديل" "View switched"))))
  (princ))

;; الحالة المناسبة لاسم الطبقة
(defun mv:state-for-layer (layer / u)
  (setq u (strcase layer))
  (cond ((wcmatch u "*PLAN*") "Plan")
        ((wcmatch u "*ELEV*") "Elevation")
        ((wcmatch u "*SECT*") "Section")))

;; 3) AutoViewByLayer: يطبق على كل مراجع الكتل حسب طبقتها
(defun AutoViewByLayer (/ ss i ename state done failed r)
  (setq done 0 failed 0 i 0 ss (ssget "_X" '((0 . "INSERT"))))
  (if ss
    (repeat (sslength ss)
      (setq ename (ssname ss i) i (1+ i)
            state (mv:state-for-layer (cdr (assoc 8 (entget ename)))))
      (if state
        (progn
          (setq r (mv:try 'mv:set-view (list ename state)))
          (if (and (car r) (cdr r)) (setq done (1+ done)) (setq failed (1+ failed)))))))
  (mv:msg (strcat "نجح: " (itoa done) " ، فشل: " (itoa failed))
          (strcat "OK: " (itoa done) ", failed: " (itoa failed)))
  (list done failed))

;; 4) BatchInsertBlocks: إدراج كل ملفات DWG في مجلد على شكل شبكة
(defun BatchInsertBlocks (/ pick folder files base gap n path doc space pt r failures ok log fh)
  (setq pick (getfiled "اختر أي ملف داخل المجلد | Pick any DWG in the folder" "" "dwg" 0))
  (cond
    ((not pick) (mv:msg "أُلغيت العملية" "Cancelled"))
    ((not (setq folder (strcat (vl-filename-directory pick) "\\")
                files (vl-directory-files folder "*.dwg" 1)))
     (mv:msg "لا توجد ملفات DWG" "No DWG files found"))
    ((not (setq base (getpoint "\nنقطة البداية | Start point: ")))
     (mv:msg "أُلغيت العملية" "Cancelled"))
    (T
     (initget 6)
     (setq gap (getdist "\nالمسافة بين الكتل | Spacing <3000>: "))
     (if (not gap) (setq gap 3000.0))
     (setq doc (vla-get-ActiveDocument (vlax-get-acad-object))
           space (if (= (getvar "CVPORT") 1) (vla-get-PaperSpace doc) (vla-get-ModelSpace doc))
           base (trans base 1 0)
           n 0 ok 0 failures '())
     (foreach f (acad_strlsort files)
       (setq path (strcat folder f))
       (cond
         ((= (strcase path) (strcase (strcat (getvar "DWGPREFIX") (getvar "DWGNAME"))))
          (setq failures (cons (strcat f " : الرسم الحالي | current drawing") failures)))
         ((not (and (vl-file-size path) (> (vl-file-size path) 0)))
          (setq failures (cons (strcat f " : ملف فارغ أو غير مقروء | empty/unreadable") failures)))
         (T
          (setq pt (list (+ (car base) (* gap (rem n 5))) (- (cadr base) (* gap (/ n 5))) (caddr base))
                r (mv:try 'vla-InsertBlock (list space (vlax-3d-point pt) path 1.0 1.0 1.0 0.0)))
          (if (car r)
            (setq ok (1+ ok) n (1+ n))
            (setq failures (cons (strcat f " : " (cdr r)) failures))))))
     (if failures
       (progn
         (setq log (strcat (getvar "TEMPPREFIX") "mvassist-failures.log"))
         (if (setq fh (open log "a"))
           (progn (foreach line (reverse failures) (write-line line fh)) (close fh)))
         (mv:msg (strcat "سجل الأخطاء: " log) (strcat "Failure log: " log))))
     (mv:msg (strcat "أُدرج: " (itoa ok) " ، فشل: " (itoa (length failures)))
             (strcat "Inserted: " (itoa ok) ", failed: " (itoa (length failures))))))
  (princ))

;; تشغيل أمر داخل علامة تراجع واحدة (U تتراجع عن العملية كلها)
(defun mv:run (fn / doc r)
  (setq doc (vla-get-ActiveDocument (vlax-get-acad-object)))
  (vla-StartUndoMark doc)
  (setq r (mv:try fn nil))
  (vla-EndUndoMark doc)
  (if (not (car r)) (mv:msg "خطأ أو إلغاء" (cdr r)))
  (princ))

(defun c:SMARTVIEW () (mv:run 'SmartViewSwitch))
(defun c:AUTOVIEW () (mv:run 'AutoViewByLayer))
(defun c:BATCHINSERT () (mv:run 'BatchInsertBlocks))

;; 5) MVASSIST: القائمة التفاعلية
(defun c:MVASSIST (/ k)
  (while
    (progn
      (initget "Switch Auto Batch Check eXit")
      (setq k (getkword "\nMVASSIST [Switch/Auto/Batch/Check/eXit] <eXit>: "))
      (and k (/= k "eXit")))
    (cond
      ((= k "Switch") (c:SMARTVIEW))
      ((= k "Auto") (c:AUTOVIEW))
      ((= k "Batch") (c:BATCHINSERT))
      ((= k "Check") (mv:run 'mv:check))))
  (princ))

;; فحص: هل الكتلة المختارة تملك خاصية رؤية؟ وما حالاتها؟
(defun mv:check (/ sel prop)
  (if (and (setq sel (entsel "\nاختر كتلة | Select block: "))
           (= (cdr (assoc 0 (entget (car sel)))) "INSERT")
           (setq prop (GetVisibilityProperty (vlax-ename->vla-object (car sel)))))
    (progn (princ (strcat "\n" (vla-get-PropertyName prop) " : ")) (prin1 (mv:allowed prop)))
    (mv:msg "لا توجد خاصية رؤية" "No visibility property")))

(mv:msg "تم تحميل MVASSIST" "MVASSIST loaded")
(princ)
