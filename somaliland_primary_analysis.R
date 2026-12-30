# Multilevel Beta-Binomial Modelling of Examination Performance
# Somaliland National Primary Examination 2026
# Mukhtar Abdi Hassan and Saralees Nadarajah

library(readxl)
library(glmmTMB)
library(ggplot2)
library(statmod)

dir.create("results", showWarnings = FALSE)
theme_set(theme_minimal() + theme(legend.position = "bottom"))

subjects <- c("Mathematics", "Islamic", "Somali", "Arabic", "English", "Science", "Social")

# Data
# The workbook holds pupil records, so it is not shared here
file <- "Primary_Examination_2026.xlsx"
tools::md5sum(file)
raw <- as.data.frame(read_excel(file, sheet = "Primary", col_types = "text"))
str(raw)

# Marks
raw$Mathematics <- raw$Maths
for (s in subjects) raw[[s]] <- as.numeric(raw[[s]])
raw$Total <- rowSums(raw[subjects])
raw$Reported <- as.numeric(raw$Finaltotal)

# Gender, ownership and residence
raw$Gender <- factor(raw$Sex, levels = c("M", "F"), labels = c("Male", "Female"))
raw$SchoolType <- factor(raw$Ownershipone, levels = c("Public", "Private"))
raw$Residence <- factor(raw$Location, levels = c("Urban", "Rural"))

# District and region names
raw$District[raw$District == "Hargaysa"] <- "Hargeysa"
raw$District[raw$District == "Booram"] <- "Boorama"
raw$District[raw$District == "Primary"] <- NA
raw$Region[raw$Region == "MaroodiJeeh"] <- "Maroodi Jeex"
raw$Region[raw$Region == "Dadmadheedh"] <- "Daadmadheedh"

# Regular Primary pupils only (ABE is left out)
raw$Row <- 1:nrow(raw)
raw$Type <- toupper(raw$Type)
raw$Mismatch <- raw$Total != raw$Reported
primary <- raw[raw$Type == "PRIMARY", ]

# Table 2: analytical sample
table(raw$Type)
table(primary$Mismatch)
table(is.na(primary$District))
used <- !primary$Mismatch & !is.na(primary$District)
final <- primary[used, ]
excluded <- primary[!used, ]
nrow(final)
stopifnot(nrow(final) == 25184)

table_2 <- data.frame(
  Records = nrow(raw), ABE = sum(raw$Type == "ABE"), Regular = nrow(primary),
  Mismatch = sum(primary$Mismatch), NoDistrict = sum(is.na(primary$District)),
  Final = nrow(final), Marks = 7 * nrow(final), Zeros = sum(primary[subjects] == 0))
table_2
write.csv(table_2, "results/Table_2.csv", row.names = FALSE)

# Table 3: retained and excluded records
table_3 <- data.frame(
  Group = c("Retained", "Excluded"),
  Pupils = c(nrow(final), nrow(excluded)),
  Mean = c(mean(rowMeans(final[subjects])), mean(rowMeans(excluded[subjects]))),
  Female = 100 * c(mean(final$Gender == "Female"), mean(excluded$Gender == "Female")),
  Private = 100 * c(mean(final$SchoolType == "Private"), mean(excluded$SchoolType == "Private")))
table_3
write.csv(table_3, "results/Table_3.csv", row.names = FALSE)

# Long format: one row for each pupil and subject
make_long <- function(d) {
  long <- d[rep(1:nrow(d), times = 7), c("Row", "Gender", "SchoolType", "Residence", "District", "Region")]
  long$Subject <- factor(rep(subjects, each = nrow(d)), levels = subjects)
  long$Score <- unlist(d[subjects], use.names = FALSE)
  long$PupilID <- factor(long$Row)
  long$Region <- factor(long$Region)
  long$DistrictID <- interaction(long$Region, long$District, sep = "::", drop = TRUE)
  long$DistrictSubjectID <- interaction(long$DistrictID, long$Subject, sep = "::", drop = TRUE)
  long
}
long <- make_long(final)
dim(long)


# Descriptive statistics

# Table 6: marks by subject
table_6 <- data.frame(
  Subject = subjects,
  Mean = sapply(final[subjects], mean),
  SD = sapply(final[subjects], sd),
  Median = sapply(final[subjects], median),
  P10 = sapply(final[subjects], quantile, 0.10),
  P90 = sapply(final[subjects], quantile, 0.90),
  Below50 = 100 * colMeans(final[subjects] < 50),
  Perfect = 100 * colMeans(final[subjects] == 100),
  Zero = 100 * colMeans(final[subjects] == 0),
  Even = 100 * colMeans(final[subjects] %% 2 == 0))
table_6
write.csv(table_6, "results/Table_6.csv", row.names = FALSE)

# Table 7: even marks by score band
even <- function(x) 100 * mean(x %% 2 == 0)
table_7 <- data.frame(
  Subject = subjects,
  Marks_0_49 = sapply(final[subjects], function(x) even(x[x < 50])),
  Marks_50_89 = sapply(final[subjects], function(x) even(x[x >= 50 & x < 90])),
  Marks_90_100 = sapply(final[subjects], function(x) even(x[x >= 90])),
  All = sapply(final[subjects], even))
table_7
write.csv(table_7, "results/Table_7.csv", row.names = FALSE)

# Figure 1: distribution of marks
observed <- as.data.frame(table(Score = factor(long$Score, levels = 0:100), Subject = long$Subject))
observed$Score <- as.numeric(as.character(observed$Score))
observed$Observed <- observed$Freq / nrow(final)
observed$Mark <- ifelse(observed$Score %% 2 == 0, "Even mark", "Odd mark")
ggplot(observed, aes(x = Score, y = 100 * Observed, fill = Mark)) +
  geom_bar(stat = "identity") +
  facet_wrap(~ Subject, ncol = 2, scales = "free_y") +
  scale_fill_manual(values = c("#0072B2", "#E69F00")) +
  labs(x = "Examination mark (0-100)", y = "Pupils (%)", fill = "")
ggsave("results/Figure_1.png", width = 7, height = 8, bg = "white")

# Figure 2: correlations between subjects
r <- cor(final[subjects])
round(r, 2)
lower <- which(lower.tri(r), arr.ind = TRUE)
cor_data <- data.frame(
  Subject1 = factor(subjects[lower[, 2]], levels = subjects),
  Subject2 = factor(subjects[lower[, 1]], levels = rev(subjects)),
  r = r[lower])
ggplot(cor_data, aes(x = Subject1, y = Subject2, fill = r)) +
  geom_tile(colour = "white") +
  geom_text(aes(label = sprintf("%.2f", r))) +
  scale_fill_gradient(low = "#F7FBFF", high = "#3182BD", limits = c(0, max(cor_data$r))) +
  labs(x = "", y = "", fill = "Pearson r") +
  theme(axis.text.x = element_text(angle = 45, hjust = 1))
ggsave("results/Figure_2.png", width = 5.5, height = 5, bg = "white")

# Table 8: group means, Welch t-test and Mann-Whitney test
table_8 <- NULL
for (g in c("Gender", "SchoolType", "Residence")) {
  for (s in subjects) {
    a <- final[final[[g]] == levels(final[[g]])[2], s]
    b <- final[final[[g]] == levels(final[[g]])[1], s]
    pooled <- sqrt(((length(a) - 1) * var(a) + (length(b) - 1) * var(b)) / (length(a) + length(b) - 2))
    table_8 <- rbind(table_8, data.frame(
      Group = levels(final[[g]])[2], Versus = levels(final[[g]])[1], Subject = s,
      Mean1 = mean(a), SD1 = sd(a), Mean2 = mean(b), SD2 = sd(b),
      Difference = mean(a) - mean(b), Cohen_d = (mean(a) - mean(b)) / pooled,
      p_Welch = t.test(a, b)$p.value, p_MannWhitney = wilcox.test(a, b, exact = FALSE)$p.value))
  }
}
table_8$p_Welch <- p.adjust(table_8$p_Welch, "holm")
table_8$p_MannWhitney <- p.adjust(table_8$p_MannWhitney, "holm")
table_8
write.csv(table_8, "results/Table_8.csv", row.names = FALSE)

# Figure 6: mean marks by district
district <- aggregate(Score ~ DistrictID + District + Region + Subject, data = long, FUN = mean)
district$Label <- reorder(paste0(district$District, " (", district$Region, ")"), district$Score)
ggplot(district, aes(x = Subject, y = Label, fill = Score)) +
  geom_tile(colour = "white") +
  geom_text(aes(label = round(Score)), colour = ifelse(district$Score > 72, "white", "black"), size = 3) +
  scale_fill_gradient(low = "#F7FBFF", high = "#08306B") +
  labs(x = "", y = "", fill = "Mean mark") +
  theme(axis.text.x = element_text(angle = 45, hjust = 1))
ggsave("results/Figure_6.png", width = 7, height = 6.5, bg = "white")


# Binomial and Beta-Binomial fits, one subject at a time

# Beta-Binomial probability of mark y
dbb <- function(y, mu, phi) {
  exp(lchoose(100, y) + lbeta(y + mu * phi, 100 - y + (1 - mu) * phi) - lbeta(mu * phi, (1 - mu) * phi))
}

# Table 9 and Table 22
table_9 <- NULL
table_22 <- NULL
curves <- NULL
for (s in subjects) {
  d <- long[long$Subject == s, ]
  bin <- glm(cbind(Score, 100 - Score) ~ 1, family = binomial, data = d)
  bb <- glmmTMB(cbind(Score, 100 - Score) ~ 1, family = betabinomial, data = d)
  mu <- plogis(fixef(bb)$cond[[1]])
  phi <- sigma(bb)
  p <- dbb(0:100, mu, phi)
  obs <- observed$Observed[observed$Subject == s]
  table_9 <- rbind(table_9, data.frame(
    Subject = s, Mean = mu, Phi = phi, Rho = 1 / (1 + phi),
    AIC_Binomial = AIC(bin), AIC_BetaBinomial = AIC(bb), MaxGap = max(abs(cumsum(obs) - cumsum(p)))))
  table_22 <- rbind(table_22, data.frame(
    Subject = s,
    Even_obs = 100 * sum(obs[seq(1, 101, 2)]), Even_fit = 100 * sum(p[seq(1, 101, 2)]),
    Perfect_obs = 100 * obs[101], Perfect_fit = 100 * p[101],
    Below50_obs = 100 * sum(obs[1:50]), Below50_fit = 100 * sum(p[1:50])))
  curves <- rbind(curves,
    data.frame(Subject = s, Score = 0:100, P = dbinom(0:100, 100, mean(d$Score) / 100), Fit = "Binomial"),
    data.frame(Subject = s, Score = 0:100, P = p, Fit = "Beta-Binomial"))
}
table_9
table_22
write.csv(table_9, "results/Table_9.csv", row.names = FALSE)
write.csv(table_22, "results/Table_22.csv", row.names = FALSE)

# Figure 3
curves$Subject <- factor(curves$Subject, levels = subjects)
curves$Fit <- factor(curves$Fit, levels = c("Binomial", "Beta-Binomial"))
ggplot(observed, aes(x = Score)) +
  geom_bar(aes(y = Observed), stat = "identity", fill = "grey80") +
  geom_line(data = curves, aes(y = P, colour = Fit, linetype = Fit)) +
  facet_wrap(~ Subject, ncol = 2, scales = "free_y") +
  scale_colour_manual(values = c("#D55E00", "#0072B2")) +
  scale_linetype_manual(values = c("dashed", "solid")) +
  labs(x = "Examination mark (0-100)", y = "Probability", colour = "", linetype = "")
ggsave("results/Figure_3.png", width = 7, height = 8, bg = "white")


# Multilevel models (these take several hours)
ctrl <- glmmTMBControl(profile = TRUE, optCtrl = list(iter.max = 1200, eval.max = 1800))

# Model A: Binomial
model_A <- glm(cbind(Score, 100 - Score) ~ Subject, family = binomial, data = long)

# Model B: Beta-Binomial
model_B <- glmmTMB(cbind(Score, 100 - Score) ~ Subject,
                   dispformula = ~ 0 + Subject, family = betabinomial, data = long, control = ctrl)

# Model C: covariates
model_C <- glmmTMB(cbind(Score, 100 - Score) ~ Subject * (Gender + SchoolType + Residence) + Region,
                   dispformula = ~ 0 + Subject, family = betabinomial, data = long, control = ctrl)

# Model D: pupil random intercept
model_D <- update(model_C, . ~ . + (1 | PupilID))

# Model E: district random intercept
model_E <- update(model_C, . ~ . + (1 | PupilID) + (1 | DistrictID))

# Model F: district-by-subject random intercept (principal model)
model_F <- update(model_C, . ~ . + (1 | PupilID) + (1 | DistrictID) + (1 | DistrictSubjectID))
summary(model_F)
saveRDS(model_F, "model_F.rds")   # holds pupil records, do not upload

# Table 10: model comparison
table_10 <- data.frame(
  Model = c("A", "B", "C", "D", "E", "F"),
  k = c(attr(logLik(model_A), "df"), attr(logLik(model_B), "df"), attr(logLik(model_C), "df"),
        attr(logLik(model_D), "df"), attr(logLik(model_E), "df"), attr(logLik(model_F), "df")),
  LogLik = c(logLik(model_A), logLik(model_B), logLik(model_C), logLik(model_D), logLik(model_E), logLik(model_F)),
  AIC = c(AIC(model_A), AIC(model_B), AIC(model_C), AIC(model_D), AIC(model_E), AIC(model_F)),
  BIC = c(BIC(model_A), BIC(model_B), BIC(model_C), BIC(model_D), BIC(model_E), BIC(model_F)))
table_10$DeltaAIC <- table_10$AIC - min(table_10$AIC)
table_10
write.csv(table_10, "results/Table_10.csv", row.names = FALSE)

# Table 11: dispersion index
table_11 <- data.frame(
  Subject = subjects,
  B = 1 / (1 + exp(fixef(model_B)$disp)), C = 1 / (1 + exp(fixef(model_C)$disp)),
  D = 1 / (1 + exp(fixef(model_D)$disp)), E = 1 / (1 + exp(fixef(model_E)$disp)),
  F = 1 / (1 + exp(fixef(model_F)$disp)), Phi_F = exp(fixef(model_F)$disp))
table_11$Reduction <- 100 * (1 - table_11$F / table_11$B)
table_11
write.csv(table_11, "results/Table_11.csv", row.names = FALSE)
rm(model_A, model_B, model_C, model_D, model_E)

# Table 12: fixed effects
table_12 <- as.data.frame(summary(model_F)$coefficients$cond)
names(table_12) <- c("Estimate", "SE", "z", "p")
table_12$OR <- exp(table_12$Estimate)
table_12$Lower <- exp(table_12$Estimate - 1.96 * table_12$SE)
table_12$Upper <- exp(table_12$Estimate + 1.96 * table_12$SE)
round(table_12, 4)
write.csv(table_12, "results/Table_12.csv")

# Table 17: regions compared with Awdal
table_17 <- table_12[grep("^Region", rownames(table_12)), ]
region <- sub("^Region", "", rownames(table_17))
table_17$Pupils <- as.numeric(table(final$Region)[region])
table_17$Districts <- as.numeric(tapply(final$District, final$Region, function(x) length(unique(x)))[region])
table_17
write.csv(table_17, "results/Table_17.csv")

# Table 19: random-intercept variances
variances <- function(model) sapply(VarCorr(model)$cond, function(v) mean(diag(as.matrix(v))))
ci <- confint(model_F, parm = "theta_")
table_19 <- data.frame(Variance = variances(model_F), Lower = ci[, 1]^2, Upper = ci[, 2]^2)
table_19$SD <- sqrt(table_19$Variance)
table_19$Share <- 100 * table_19$Variance / sum(table_19$Variance)
table_19
write.csv(table_19, "results/Table_19.csv")

# Table 20: district effects
re <- as.data.frame(ranef(model_F))
table_20 <- re[re$grpvar == "DistrictID", c("grp", "condval", "condsd")]
names(table_20) <- c("District", "Mode", "SD")
table_20$Lower <- table_20$Mode - 1.96 * table_20$SD
table_20$Upper <- table_20$Mode + 1.96 * table_20$SD
table_20 <- table_20[order(-table_20$Mode), ]
table_20
write.csv(table_20, "results/Table_20.csv", row.names = FALSE)

# Figure 7
place <- do.call(rbind, strsplit(as.character(table_20$District), "::"))
table_20$Label <- paste0(place[, 2], " (", place[, 1], ")")
table_20$Group <- ifelse(place[, 1] %in% place[duplicated(place[, 1]), 1],
                         "Region has 2+ districts", "Only district in its region")
ggplot(table_20, aes(x = Mode, y = reorder(Label, Mode), colour = Group, shape = Group)) +
  geom_vline(xintercept = 0, linetype = "dashed") +
  geom_errorbar(aes(xmin = Lower, xmax = Upper), width = 0.3, orientation = "y") +
  geom_point(size = 2) +
  scale_colour_manual(values = c("#D55E00", "#0072B2")) +
  scale_shape_manual(values = c(17, 16)) +
  labs(x = "District effect, logit scale (95% interval)", y = "", colour = "", shape = "")
ggsave("results/Figure_7.png", width = 7, height = 5.5, bg = "white")

# Table 21: district-by-subject effects
ds <- re[re$grpvar == "DistrictSubjectID", ]
ds$Subject <- factor(sub(".*::", "", ds$grp), levels = subjects)
ds$District <- sub("::[^:]*$", "", ds$grp)
table_21 <- xtabs(condval ~ District + Subject, data = ds)
round(table_21, 3)
write.csv(as.data.frame.matrix(table_21), "results/Table_21.csv")

# Table 24: fitted means as the random effects are added
X <- getME(model_F, "X")
b <- fixef(model_F)$cond
u <- ranef(model_F, condVar = FALSE)$cond
eta <- drop(X %*% b)
pupil <- u$PupilID[model_F$frame$PupilID, 1]
dist <- u$DistrictID[model_F$frame$DistrictID, 1]
distsub <- u$DistrictSubjectID[model_F$frame$DistrictSubjectID, 1]
mu <- plogis(eta + pupil + dist + distsub)
phi <- predict(model_F, type = "disp")
table_24 <- aggregate(
  cbind(Observed = long$Score, Fixed = 100 * plogis(eta), Pupil = 100 * plogis(eta + pupil),
        District = 100 * plogis(eta + pupil + dist), Full = 100 * mu),
  by = list(Subject = long$Subject), FUN = mean)
table_24$Difference <- table_24$Full - table_24$Observed
table_24
write.csv(table_24, "results/Table_24.csv", row.names = FALSE)

# Figure 10: fitted probabilities
# and probabilities for a new pupil in a new district (30 Gauss-Hermite nodes)
fitted <- NULL
gh <- gauss.quad.prob(30, "normal")
for (s in subjects) {
  i <- which(long$Subject == s)
  p <- sapply(0:100, function(y) mean(dbb(y, mu[i], phi[i])))
  new <- numeric(101)
  profile <- table(eta[i])
  for (q in 1:30) {
    mu_new <- plogis(as.numeric(names(profile)) + sqrt(sum(table_19$Variance)) * gh$nodes[q])
    new <- new + gh$weights[q] * sapply(0:100, function(y) sum(profile * dbb(y, mu_new, phi[i][1])) / length(i))
  }
  fitted <- rbind(fitted, data.frame(Subject = s, Score = 0:100, P = p, NewPupil = new))
}
fitted$Subject <- factor(fitted$Subject, levels = subjects)
write.csv(fitted, "results/Figure_10.csv", row.names = FALSE)
ggplot(observed, aes(x = Score)) +
  geom_bar(aes(y = Observed), stat = "identity", fill = "grey80") +
  geom_line(data = fitted, aes(y = P), colour = "#0072B2") +
  facet_wrap(~ Subject, ncol = 2, scales = "free_y") +
  labs(x = "Examination mark (0-100)", y = "Probability")
ggsave("results/Figure_10.png", width = 7, height = 8, bg = "white")


# Simulation from Model F

# Six features of the marks in each subject
features <- function(y) {
  as.vector(sapply(subjects, function(s) {
    x <- y[long$Subject == s]
    c(mean(x), sd(x), 100 * mean(x %% 2 == 0), 100 * mean(x == 0), 100 * mean(x == 100), 100 * mean(x < 50))
  }))
}

# 200 data sets with the fitted random effects
set.seed(20261121)
sim_1 <- replicate(200, features(rbinom(nrow(long), 100, rbeta(nrow(long), mu * phi, (1 - mu) * phi))))

# 200 data sets with new random effects
sim_2 <- NULL
for (i in seq(0, 190, by = 10)) {
  sims <- simulate(model_F, nsim = 10, seed = 20261120 + i)
  sim_2 <- cbind(sim_2, sapply(sims, function(y) features(y[, 1])))
}

# Table 23
feature_names <- c("Mean mark", "SD of marks", "Even marks (%)", "Zero marks (%)", "Marks of 100 (%)", "Marks below 50 (%)")
table_23 <- expand.grid(Feature = feature_names, Subject = subjects)
table_23$Observed <- features(long$Score)
table_23$Lower <- apply(sim_1, 1, quantile, 0.025)
table_23$Upper <- apply(sim_1, 1, quantile, 0.975)
table_23$Lower_new <- apply(sim_2, 1, quantile, 0.025)
table_23$Upper_new <- apply(sim_2, 1, quantile, 0.975)
table_23
write.csv(table_23, "results/Table_23.csv", row.names = FALSE)

# Figure 8
table_23$Result <- ifelse(table_23$Observed < table_23$Lower | table_23$Observed > table_23$Upper, "Outside", "Inside")
ggplot(table_23, aes(y = factor(Subject, levels = rev(subjects)))) +
  geom_errorbar(aes(xmin = Lower, xmax = Upper), width = 0.3, colour = "grey50", orientation = "y") +
  geom_point(aes(x = Observed, colour = Result, shape = Result), size = 2) +
  facet_wrap(~ Feature, scales = "free_x") +
  scale_colour_manual(values = c(Inside = "#009E73", Outside = "#D55E00")) +
  scale_shape_manual(values = c(Inside = 16, Outside = 17)) +
  labs(x = "Observed value (point) and simulated 95% envelope (bar)", y = "", colour = "", shape = "")
ggsave("results/Figure_8.png", width = 7.5, height = 5.2, bg = "white")

# Figure 9
table_23$Result <- ifelse(table_23$Observed < table_23$Lower_new | table_23$Observed > table_23$Upper_new, "Outside", "Inside")
ggplot(table_23, aes(y = factor(Subject, levels = rev(subjects)))) +
  geom_errorbar(aes(xmin = Lower_new, xmax = Upper_new), width = 0.3, colour = "grey50", orientation = "y") +
  geom_point(aes(x = Observed, colour = Result, shape = Result), size = 2) +
  facet_wrap(~ Feature, scales = "free_x") +
  scale_colour_manual(values = c(Inside = "#009E73", Outside = "#D55E00")) +
  scale_shape_manual(values = c(Inside = 16, Outside = 17)) +
  labs(x = "Observed value (point) and simulated 95% envelope (bar)", y = "", colour = "", shape = "")
ggsave("results/Figure_9.png", width = 7.5, height = 5.2, bg = "white")


# Adjusted differences between groups

# Odds ratio and difference in marks for each group and subject
# draws = 500 also gives a 95% interval for the difference in marks
groups <- c("GenderFemale", "SchoolTypePrivate", "ResidenceRural")
compare_groups <- function(model, draws = 0) {
  X <- getME(model, "X")
  b <- fixef(model)$cond
  V <- vcov(model)$cond
  random <- predict(model, type = "link") - drop(X %*% b)
  B <- cbind(b)
  if (draws > 0) B <- cbind(b, b + t(chol(V)) %*% matrix(rnorm(length(b) * draws), length(b)))
  result <- NULL
  for (g in groups) {
    for (s in subjects) {
      w <- names(b) %in% c(g, paste0("Subject", s, ":", g))
      logOR <- sum(b[w])
      se <- sqrt(sum(V[w, w]))
      i <- which(model$frame$Subject == s)
      X1 <- X0 <- X[i, ]
      X1[, w] <- 1
      X0[, w] <- 0
      d <- 100 * colMeans(plogis(X1 %*% B + random[i]) - plogis(X0 %*% B + random[i]))
      result <- rbind(result, data.frame(
        Group = g, Subject = s, OR = exp(logOR), Lower = exp(logOR - 1.96 * se), Upper = exp(logOR + 1.96 * se),
        SE = se, p = 2 * pnorm(-abs(logOR / se)), Marks = d[1],
        Marks_lower = quantile(d[-1], 0.025), Marks_upper = quantile(d[-1], 0.975), row.names = NULL))
    }
  }
  result$p_Holm <- p.adjust(result$p, "holm")
  result
}

# Tables 13, 14 and 15
effects_F <- compare_groups(model_F, draws = 500)
effects_F
write.csv(effects_F[1:7, ], "results/Table_13.csv", row.names = FALSE)
write.csv(effects_F[8:14, ], "results/Table_14.csv", row.names = FALSE)
write.csv(effects_F[15:21, ], "results/Table_15.csv", row.names = FALSE)

# Table 16: unadjusted and adjusted differences
table_16 <- data.frame(effects_F[c("Group", "Subject")], Unadjusted = table_8$Difference, Adjusted = effects_F$Marks)
table_16
write.csv(table_16, "results/Table_16.csv", row.names = FALSE)

# Figure 4: differences in marks
effects_F$Panel <- factor(effects_F$Group, levels = groups,
                          labels = c("Female vs male", "Private vs public", "Rural vs urban"))
ggplot(effects_F, aes(x = Marks, y = factor(Subject, levels = rev(subjects)))) +
  geom_vline(xintercept = 0, linetype = "dashed") +
  geom_errorbar(aes(xmin = Marks_lower, xmax = Marks_upper), width = 0.3, colour = "#0072B2", orientation = "y") +
  geom_point(size = 2, colour = "#0072B2") +
  facet_wrap(~ Panel) +
  labs(x = "Difference in expected mark (95% interval)", y = "")
ggsave("results/Figure_4.png", width = 7, height = 3.6, bg = "white")

# Figure 5: odds ratios
ggplot(effects_F, aes(x = OR, y = factor(Subject, levels = rev(subjects)))) +
  geom_vline(xintercept = 1, linetype = "dashed") +
  geom_errorbar(aes(xmin = Lower, xmax = Upper), width = 0.3, colour = "#0072B2", orientation = "y") +
  geom_point(size = 2, colour = "#0072B2") +
  facet_wrap(~ Panel, scales = "free_x") +
  scale_x_log10() +
  labs(x = "Adjusted odds ratio, log scale (95% interval)", y = "")
ggsave("results/Figure_5.png", width = 7.5, height = 3.6, bg = "white")

# Table A5: differences for a new pupil in a new district
gh <- gauss.quad.prob(15, "normal")
theta <- getME(model_F, "theta")
V <- model_F$sdr$cov.fixed
V <- V[c(which(rownames(V) == "beta"), which(rownames(V) == "theta")), c(which(rownames(V) == "beta"), which(rownames(V) == "theta"))]
B <- cbind(c(b, theta), c(b, theta) + t(chol(V)) %*% matrix(rnorm(nrow(V) * 500), nrow(V)))
tau <- sqrt(colSums(exp(2 * B[-(1:length(b)), ])))
B <- B[1:length(b), ]
table_A5 <- NULL
for (g in groups) {
  for (s in subjects) {
    w <- names(b) %in% c(g, paste0("Subject", s, ":", g))
    X1 <- X[long$Subject == s, ]
    same <- apply(X1, 1, paste, collapse = "")
    n <- as.numeric(table(factor(same, levels = unique(same))))
    X1 <- X0 <- X1[!duplicated(same), ]
    X1[, w] <- 1
    X0[, w] <- 0
    d <- 0
    for (q in 1:15) {
      shift <- rep(tau * gh$nodes[q], each = nrow(X1))
      d <- d + gh$weights[q] * 100 * colSums(n * (plogis(X1 %*% B + shift) - plogis(X0 %*% B + shift))) / sum(n)
    }
    table_A5 <- rbind(table_A5, data.frame(
      Group = g, Subject = s, Marks = d[1], Lower = quantile(d[-1], 0.025), Upper = quantile(d[-1], 0.975), row.names = NULL))
  }
}
table_A5
write.csv(table_A5, "results/Table_A5.csv", row.names = FALSE)


# Sensitivity models

# Table 18: region left out (G), region random (H), marks out of 50 (I)
model_G <- update(model_F, . ~ . - Region)
model_H <- update(model_F, . ~ . - Region + (1 | Region))
long$Half <- floor(long$Score / 2)
model_I <- update(model_F, cbind(Half, 50 - Half) ~ .)

table_18 <- NULL
for (m in list(model_F, model_G, model_H, model_I)) {
  v <- variances(m)
  theta <- getME(m, "theta")
  V <- m$sdr$cov.fixed
  V <- V[rownames(V) == "theta", rownames(V) == "theta"]
  se <- 2 * sqrt(V[2, 2] + V[3, 3] - 2 * V[2, 3])
  ratio <- 2 * (theta[3] - theta[2])
  OR <- compare_groups(m)$OR
  table_18 <- rbind(table_18, data.frame(
    k = attr(logLik(m), "df"), LogLik = as.numeric(logLik(m)), AIC = AIC(m), BIC = BIC(m),
    Pupil = v[["PupilID"]], District = v[["DistrictID"]], DistrictSubject = v[["DistrictSubjectID"]],
    Ratio = exp(ratio), Ratio_lower = exp(ratio - 1.96 * se), Ratio_upper = exp(ratio + 1.96 * se),
    MaxChange = 100 * max(abs(OR / effects_F$OR - 1))))
}
rownames(table_18) <- c("F", "G", "H", "I")
table_18
write.csv(table_18, "results/Table_18.csv")

# Region effects, F against G
chi <- 2 * (table_18["F", "LogLik"] - table_18["G", "LogLik"])
chi
pchisq(chi, 11, lower.tail = FALSE)
rm(model_G, model_H, model_I)

# Figure A1: observed correlations and those implied by the model
implied_correlation <- function(model, S) {
  u <- ranef(model, condVar = FALSE)$cond
  eta <- drop(getME(model, "X") %*% fixef(model)$cond) +
    u$DistrictID[model$frame$DistrictID, 1] + u$DistrictSubjectID[model$frame$DistrictSubjectID, 1]
  phi <- predict(model, type = "disp")
  e <- eigen(S)
  A <- e$vectors %*% diag(sqrt(pmax(e$values, 0)))
  n <- length(eta) / 7
  sims <- replicate(200, {
    mu <- plogis(matrix(eta, n) + matrix(rnorm(n * 7), n) %*% t(A))
    cor(matrix(rbinom(n * 7, 100, rbeta(n * 7, mu * phi, (1 - mu) * phi)), n))[lower]
  })
  rowMeans(sims)
}
set.seed(20261125)
cor_data$Implied <- implied_correlation(model_F, matrix(variances(model_F)[["PupilID"]], 7, 7))
cor_data$Difference <- cor_data$r - cor_data$Implied
cor_data
sqrt(mean(cor_data$Difference^2))
panels <- rbind(
  data.frame(cor_data[1:2], Value = cor_data$r, Panel = "Observed"),
  data.frame(cor_data[1:2], Value = cor_data$Implied, Panel = "Implied by Model F"),
  data.frame(cor_data[1:2], Value = cor_data$Difference, Panel = "Observed minus implied"))
panels$Panel <- factor(panels$Panel, levels = unique(panels$Panel))
ggplot(panels, aes(x = Subject1, y = Subject2, fill = Value)) +
  geom_tile(colour = "white") +
  geom_text(aes(label = sprintf("%.2f", Value)), size = 2.6) +
  facet_wrap(~ Panel) +
  scale_fill_gradient2(low = "#C06B44", mid = "white", high = "#2563EB", limits = c(-0.6, 0.6)) +
  labs(x = "", y = "", fill = "Correlation") +
  theme(axis.text.x = element_text(angle = 45, hjust = 1))
ggsave("results/Figure_A1.png", width = 10, height = 4.6, bg = "white")

# Model summary for Table A2
side <- function(e) ifelse(e$Lower > 1, "above 1", ifelse(e$Upper < 1, "below 1", "includes 1"))
model_row <- function(name, model, e) {
  v <- variances(model)
  changed <- side(e) != side(effects_F)
  data.frame(
    Model = name, Pupils = nlevels(droplevels(model$frame$PupilID)), Marks = nrow(model$frame),
    AIC = AIC(model), Pupil = v[["PupilID"]], District = v[["DistrictID"]], DistrictSubject = v[["DistrictSubjectID"]],
    Ratio = v[["DistrictSubjectID"]] / v[["DistrictID"]], MaxChange = 100 * max(abs(e$OR / effects_F$OR - 1)),
    Changed = paste(e$Group[changed], e$Subject[changed], side(e)[changed], collapse = "; "))
}
table_A2 <- model_row("F", model_F, effects_F)

# Model J: common dispersion
model_J <- update(model_F, dispformula = ~ 1)
effects_J <- compare_groups(model_J)
table_A2 <- rbind(table_A2, model_row("J", model_J, effects_J))
chi <- 2 * as.numeric(logLik(model_F) - logLik(model_J))
chi
pchisq(chi, 6, lower.tail = FALSE)

# Table A1: standard deviations implied by F and J
implied_sd <- function(model) {
  mu <- predict(model, type = "response")
  phi <- predict(model, type = "disp")
  v <- 100 * mu * (1 - mu) * (100 + phi) / (1 + phi)
  sqrt(tapply(v, long$Subject, mean) + tapply(100 * mu, long$Subject, var))
}
table_A1 <- data.frame(
  Subject = subjects, Rho_F = table_11$F, Rho_J = 1 / (1 + sigma(model_J)),
  SD_observed = table_6$SD, SD_F = implied_sd(model_F), SD_J = implied_sd(model_J),
  SE_ratio = tapply(effects_J$SE / effects_F$SE, factor(effects_F$Subject, levels = subjects), mean))
table_A1
write.csv(table_A1, "results/Table_A1.csv", row.names = FALSE)
rm(model_J)

# Suspected zeros: next to another zero in the same subject,
# or just above a column that was filled down by mistake
n <- nrow(raw)
suspect <- NULL
for (s in subjects) {
  x <- raw[[s]]
  before <- c(NA, x[-n])
  after <- c(x[-1], NA)
  filled <- c(raw$Mismatch[-1], FALSE)
  z <- which(x == 0 & raw$Type == "PRIMARY" & (before %in% 0 | after %in% 0 | (after %in% 1 & filled)))
  suspect <- c(suspect, paste(z, s))
}
sum(paste(long$Row, long$Subject) %in% suspect)

# The filled-down mark in each record whose total does not match
restored <- primary
restored$District[is.na(restored$District)] <- "Unrecorded"
wrong <- NULL
for (i in which(restored$Mismatch)) {
  row <- restored$Row[i]
  extra <- restored$Total[i] - restored$Reported[i]
  marks <- unlist(raw[row, subjects])
  above <- unlist(raw[row - 1, subjects])
  j <- which(marks == extra)
  if (any(above[j] == marks[j] - 1)) j <- j[above[j] == marks[j] - 1]
  wrong <- rbind(wrong, data.frame(Row = row, Subject = subjects[j[1]], Mark = marks[j[1]], Others = mean(marks[-j[1]])))
  restored[i, subjects[j[1]]] <- marks[j[1]] - extra
}
colMeans(wrong[c("Mark", "Others")])
restored <- make_long(restored)

# Second ownership field
second <- final
second$SchoolType[final$OwnershipTwo %in% "Goverment"] <- "Public"
second$SchoolType[final$OwnershipTwo %in% "Private"] <- "Private"
conflict <- second$SchoolType != final$SchoolType
table(conflict)

# Models with other versions of the data
data_K <- make_long(final[final$District != "Hargeysa", ])
data_N1 <- restored[!paste(restored$Row, restored$Subject) %in% paste(wrong$Row, wrong$Subject), ]
data_N2 <- restored
data_P1 <- long[!paste(long$Row, long$Subject) %in% suspect, ]
data_P2 <- long[long$Score > 0, ]
data_Q1 <- make_long(final[!conflict, ])
data_Q2 <- make_long(second)

# Model K: without Hargeysa
model_K <- update(model_F, data = data_K)
effects_K <- compare_groups(model_K, draws = 500)
table_A2 <- rbind(table_A2, model_row("K", model_K, effects_K))
rm(model_K)

# Model N1: excluded records restored, wrong mark missing
model_N1 <- update(model_F, data = data_N1)
table_A2 <- rbind(table_A2, model_row("N1", model_N1, compare_groups(model_N1)))
rm(model_N1)

# Model N2: excluded records restored, wrong mark corrected from the total
model_N2 <- update(model_F, data = data_N2)
table_A2 <- rbind(table_A2, model_row("N2", model_N2, compare_groups(model_N2)))
rm(model_N2)

# Model P1: suspected zeros missing
model_P1 <- update(model_F, data = data_P1)
table_A2 <- rbind(table_A2, model_row("P1", model_P1, compare_groups(model_P1)))
rm(model_P1)

# Model P2: all zeros missing
model_P2 <- update(model_F, data = data_P2)
table_A2 <- rbind(table_A2, model_row("P2", model_P2, compare_groups(model_P2)))
rm(model_P2)

# Model Q1: conflicting ownership dropped
model_Q1 <- update(model_F, data = data_Q1)
table_A2 <- rbind(table_A2, model_row("Q1", model_Q1, compare_groups(model_Q1)))
rm(model_Q1)

# Model Q2: second ownership field
model_Q2 <- update(model_F, data = data_Q2)
table_A2 <- rbind(table_A2, model_row("Q2", model_Q2, compare_groups(model_Q2)))
rm(model_Q2)

# Row blocks: neighbouring rows with the same district, ownership and residence
# There is no school code in the workbook, so these stand in for schools
key <- paste(raw$Type, raw$Region, raw$District, raw$SchoolType, raw$Residence)
raw$Block <- cumsum(c(TRUE, key[-1] != key[-n]))
size <- table(raw$Block[final$Row])
length(size)
summary(as.numeric(size))

# Correlation between the mean marks of pupils 1, 10 and 30 rows apart
average <- ifelse(raw$Type == "PRIMARY", rowMeans(raw[subjects]), NA)
average <- average - ave(average, key, FUN = function(x) mean(x, na.rm = TRUE))
for (k in c(1, 10, 30)) {
  i <- 1:(n - k)
  i <- i[raw$Block[i] == raw$Block[i + k] & raw$Type[i] == "PRIMARY"]
  print(c(k, cor(average[i], average[i + k])))
}

# Model M: row blocks
long$BlockID <- factor(raw$Block[long$Row])
long$BlockSubjectID <- interaction(long$BlockID, long$Subject, drop = TRUE)
model_M <- update(model_F, . ~ . + (1 | BlockID) + (1 | BlockSubjectID), data = long)
effects_M <- compare_groups(model_M, draws = 500)
table_A2 <- rbind(table_A2, model_row("M", model_M, effects_M))
variances(model_M)
rm(model_M)

# Table A3
table_A3 <- data.frame(effects_F[c("Group", "Subject", "OR", "Lower", "Upper")],
                       OR_M = effects_M$OR, Lower_M = effects_M$Lower, Upper_M = effects_M$Upper,
                       SE_ratio = effects_M$SE / effects_F$SE, p_Holm_M = effects_M$p_Holm)
table_A3
write.csv(table_A3, "results/Table_A3.csv", row.names = FALSE)

# Model K2: without Hargeysa, with row blocks
data_K$BlockID <- factor(raw$Block[data_K$Row])
data_K$BlockSubjectID <- interaction(data_K$BlockID, data_K$Subject, drop = TRUE)
model_K2 <- update(model_F, . ~ . + (1 | BlockID) + (1 | BlockSubjectID), data = data_K)
effects_K2 <- compare_groups(model_K2, draws = 500)
table_A2 <- rbind(table_A2, model_row("K2", model_K2, effects_K2))
rm(model_K2)

# Table A4
unadjusted <- function(d) {
  c(colMeans(d[d$Gender == "Female", subjects]) - colMeans(d[d$Gender == "Male", subjects]),
    colMeans(d[d$SchoolType == "Private", subjects]) - colMeans(d[d$SchoolType == "Public", subjects]),
    colMeans(d[d$Residence == "Rural", subjects]) - colMeans(d[d$Residence == "Urban", subjects]))
}
table_A4 <- data.frame(
  effects_F[c("Group", "Subject")], All = unadjusted(final),
  Hargeysa = unadjusted(final[final$District == "Hargeysa", ]),
  Without = unadjusted(final[final$District != "Hargeysa", ]),
  F = effects_F$Marks,
  K = effects_K$Marks, K_lower = effects_K$Marks_lower, K_upper = effects_K$Marks_upper,
  K2 = effects_K2$Marks, K2_lower = effects_K2$Marks_lower, K2_upper = effects_K2$Marks_upper)
table_A4
write.csv(table_A4, "results/Table_A4.csv", row.names = FALSE)

# Model L: one pupil factor with a loading for each subject (the slowest model)
theta <- getME(model_F, "theta")
model_L <- glmmTMB(cbind(Score, 100 - Score) ~ Subject * (Gender + SchoolType + Residence) + Region +
                     rr(0 + Subject | PupilID, d = 1) + (1 | DistrictID) + (1 | DistrictSubjectID),
                   dispformula = ~ 0 + Subject, family = betabinomial, data = long, control = ctrl,
                   start = list(theta = c(rep(exp(theta[1]), 7), theta[2:3])))
effects_L <- compare_groups(model_L)
table_A2 <- rbind(table_A2, model_row("L", model_L, effects_L))
S <- VarCorr(model_L)$cond$PupilID
cor_data$Implied_L <- implied_correlation(model_L, matrix(S, 7, 7))
cor_data
sqrt(mean((cor_data$r - cor_data$Implied_L)^2))
write.csv(cor_data, "results/Figure_A1.csv", row.names = FALSE)

# Table A2
table_A2$DeltaAIC <- table_A2$AIC - table_A2$AIC[1]
table_A2$DeltaAIC[table_A2$Marks != nrow(long)] <- NA   # not comparable, different data
table_A2
write.csv(table_A2, "results/Table_A2.csv", row.names = FALSE)

sessionInfo()
