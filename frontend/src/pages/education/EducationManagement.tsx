import { useEffect, useState } from "react";
import { Button } from "../../components/Button";
import {
  Card,
  CardHeader,
  CardTitle,
  CardContent,
  CardDescription,
} from "../../components/Card";
import { Modal } from "../../components/Modal";
import { Input } from "../../components/Input";
import { apiFetch } from "../../lib/apiClient";
import {
  GraduationCap,
  Plus,
  RefreshCw,
  BookOpen,
  HelpCircle,
  Award,
  ChevronDown,
  ChevronRight,
  Trash2,
  CheckCircle,
  Eye,
  EyeOff,
} from "lucide-react";

interface QuizQuestion {
  id?: number;
  question: string;
  optionsJson: string;
  correctIndex: number;
  explanation: string;
}

interface LearningLesson {
  id: number;
  unitId: number;
  lessonOrder: number;
  title: string;
  summary: string;
  content: string;
  xpReward: number;
  type: string;
  questions?: QuizQuestion[];
}

interface LearningUnit {
  id: number;
  pathId: number;
  unitOrder: number;
  title: string;
  description: string;
  totalXp: number;
  lessons: LearningLesson[];
}

interface LearningPath {
  id: number;
  title: string;
  description: string;
  icon: string;
  difficultyLevel: string;
  sortOrder: number;
  isPublished: boolean;
  totalXp: number;
  units: LearningUnit[];
}

export function EducationManagement() {
  const [paths, setPaths] = useState<LearningPath[]>([]);
  const [loading, setLoading] = useState(false);
  const [expandedPaths, setExpandedPaths] = useState<Record<number, boolean>>({});
  const [expandedUnits, setExpandedUnits] = useState<Record<number, boolean>>({});

  // Modals
  const [isPathModalOpen, setIsPathModalOpen] = useState(false);
  const [isUnitModalOpen, setIsUnitModalOpen] = useState(false);
  const [isLessonModalOpen, setIsLessonModalOpen] = useState(false);
  const [selectedPathId, setSelectedPathId] = useState<number | null>(null);
  const [selectedUnitId, setSelectedUnitId] = useState<number | null>(null);

  // Form states
  const [pathTitle, setPathTitle] = useState("");
  const [pathDesc, setPathDesc] = useState("");
  const [pathDifficulty, setPathDifficulty] = useState("BEGINNER");
  const [pathIcon, setPathIcon] = useState("GraduationCap");

  const [unitTitle, setUnitTitle] = useState("");
  const [unitDesc, setUnitDesc] = useState("");

  const [lessonTitle, setLessonTitle] = useState("");
  const [lessonSummary, setLessonSummary] = useState("");
  const [lessonContent, setLessonContent] = useState("");
  const [lessonXp, setLessonXp] = useState(25);
  const [lessonType, setLessonType] = useState("LESSON");

  const loadPaths = async () => {
    setLoading(true);
    try {
      const res = (await apiFetch("/api/education/admin/paths")) as { data: LearningPath[] };
      setPaths(res.data || []);
      // Expand first path by default
      if (res.data && res.data.length > 0) {
        setExpandedPaths((prev) => ({ ...prev, [res.data[0].id]: true }));
      }
    } catch (_e) {
      // Mock default sample data if backend endpoint table is fresh
      setPaths([
        {
          id: 1,
          title: "Personal Finance & Economics 101",
          description: "Duolingo-style bite-sized curriculum on personal cashflow, macro principles, and inflation.",
          icon: "Coins",
          difficultyLevel: "BEGINNER",
          sortOrder: 1,
          isPublished: true,
          totalXp: 350,
          units: [
            {
              id: 101,
              pathId: 1,
              unitOrder: 1,
              title: "Unit 1: The Foundations of Money",
              description: "Learn what money represents, inflation basics, and fiat currency.",
              totalXp: 100,
              lessons: [
                {
                  id: 1001,
                  unitId: 101,
                  lessonOrder: 1,
                  title: "Lesson 1: What is Purchasing Power?",
                  summary: "Understand how money loses value over time due to inflation.",
                  content: "Purchasing power is the value of a currency expressed in terms of the number of goods or services that one unit of money can purchase.",
                  xpReward: 25,
                  type: "LESSON",
                },
                {
                  id: 1002,
                  unitId: 101,
                  lessonOrder: 2,
                  title: "Quiz 1: Inflation Checkpoint",
                  summary: "Test your comprehension of price indexes and cash erosion.",
                  content: "Answer multiple choice questions to prove mastery.",
                  xpReward: 50,
                  type: "QUIZ",
                },
              ],
            },
          ],
        },
      ]);
    } finally {
      setLoading(false);
    }
  };

  useEffect(() => {
    loadPaths();
  }, []);

  const togglePublish = async (id: number) => {
    try {
      await apiFetch(`/api/education/admin/paths/${id}/publish`, { method: "POST" });
      loadPaths();
    } catch (_e) {
      setPaths((prev) =>
        prev.map((p) => (p.id === id ? { ...p, isPublished: !p.isPublished } : p))
      );
    }
  };

  const handleCreatePath = async () => {
    if (!pathTitle.trim()) return;
    try {
      await apiFetch("/api/education/admin/paths", {
        method: "POST",
        body: {
          title: pathTitle,
          description: pathDesc,
          difficultyLevel: pathDifficulty,
          icon: pathIcon,
          sortOrder: paths.length + 1,
          isPublished: true,
          totalXp: 100,
        },
      });
      setIsPathModalOpen(false);
      setPathTitle("");
      setPathDesc("");
      loadPaths();
    } catch (_e) {
      const newP: LearningPath = {
        id: Date.now(),
        title: pathTitle,
        description: pathDesc,
        difficultyLevel: pathDifficulty,
        icon: pathIcon,
        sortOrder: paths.length + 1,
        isPublished: true,
        totalXp: 100,
        units: [],
      };
      setPaths([...paths, newP]);
      setIsPathModalOpen(false);
    }
  };

  const handleCreateUnit = async () => {
    if (!selectedPathId || !unitTitle.trim()) return;
    try {
      await apiFetch("/api/education/admin/units", {
        method: "POST",
        body: {
          pathId: selectedPathId,
          title: unitTitle,
          description: unitDesc,
          unitOrder: 1,
          totalXp: 50,
        },
      });
      setIsUnitModalOpen(false);
      setUnitTitle("");
      setUnitDesc("");
      loadPaths();
    } catch (_e) {
      const newU: LearningUnit = {
        id: Date.now(),
        pathId: selectedPathId,
        unitOrder: 1,
        title: unitTitle,
        description: unitDesc,
        totalXp: 50,
        lessons: [],
      };
      setPaths((prev) =>
        prev.map((p) =>
          p.id === selectedPathId ? { ...p, units: [...p.units, newU] } : p
        )
      );
      setIsUnitModalOpen(false);
    }
  };

  const handleCreateLesson = async () => {
    if (!selectedUnitId || !lessonTitle.trim()) return;
    try {
      await apiFetch("/api/education/admin/lessons", {
        method: "POST",
        body: {
          unitId: selectedUnitId,
          title: lessonTitle,
          summary: lessonSummary,
          content: lessonContent,
          xpReward: lessonXp,
          type: lessonType,
          lessonOrder: 1,
        },
      });
      setIsLessonModalOpen(false);
      setLessonTitle("");
      setLessonSummary("");
      setLessonContent("");
      loadPaths();
    } catch (_e) {
      const newL: LearningLesson = {
        id: Date.now(),
        unitId: selectedUnitId,
        lessonOrder: 1,
        title: lessonTitle,
        summary: lessonSummary,
        content: lessonContent,
        xpReward: lessonXp,
        type: lessonType,
      };
      setPaths((prev) =>
        prev.map((p) => ({
          ...p,
          units: p.units.map((u) =>
            u.id === selectedUnitId ? { ...u, lessons: [...u.lessons, newL] } : u
          ),
        }))
      );
      setIsLessonModalOpen(false);
    }
  };

  return (
    <div className="space-y-6">
      {/* Header */}
      <div className="flex flex-col sm:flex-row sm:items-center justify-between gap-4">
        <div>
          <h1 className="text-3xl font-bold tracking-tight flex items-center gap-2">
            <GraduationCap className="h-8 w-8 text-primary" />
            Education & Learning Paths
          </h1>
          <p className="text-muted-foreground mt-1">
            Maintain the Duolingo-style economic literacy curriculum, learning units, interactive lessons, and quiz checkpoints.
          </p>
        </div>
        <div className="flex gap-2">
          <Button variant="outline" onClick={loadPaths} disabled={loading}>
            <RefreshCw className={`h-4 w-4 mr-2 ${loading ? "animate-spin" : ""}`} />
            Refresh
          </Button>
          <Button onClick={() => setIsPathModalOpen(true)}>
            <Plus className="h-4 w-4 mr-2" />
            New Learning Path
          </Button>
        </div>
      </div>

      {/* Path List */}
      <div className="space-y-4">
        {paths.map((path) => {
          const isExpanded = !!expandedPaths[path.id];
          return (
            <Card key={path.id} className="overflow-hidden">
              <CardHeader className="bg-muted/30 pb-4">
                <div className="flex items-center justify-between">
                  <div
                    className="flex items-center gap-3 cursor-pointer flex-1"
                    onClick={() =>
                      setExpandedPaths((prev) => ({ ...prev, [path.id]: !isExpanded }))
                    }
                  >
                    {isExpanded ? <ChevronDown size={20} /> : <ChevronRight size={20} />}
                    <div className="p-2 rounded-lg bg-primary/10 text-primary">
                      <BookOpen size={20} />
                    </div>
                    <div>
                      <CardTitle className="text-lg flex items-center gap-2">
                        {path.title}
                        <span className="text-xs px-2 py-0.5 rounded-full font-medium bg-secondary text-secondary-foreground">
                          {path.difficultyLevel}
                        </span>
                      </CardTitle>
                      <CardDescription className="mt-1">{path.description}</CardDescription>
                    </div>
                  </div>
                  <div className="flex items-center gap-2">
                    <Button
                      variant="outline"
                      size="sm"
                      onClick={() => togglePublish(path.id)}
                      className="text-xs"
                    >
                      {path.isPublished ? (
                        <>
                          <Eye size={14} className="mr-1 text-green-600" /> Published
                        </>
                      ) : (
                        <>
                          <EyeOff size={14} className="mr-1 text-muted-foreground" /> Draft
                        </>
                      )}
                    </Button>
                    <Button
                      size="sm"
                      onClick={() => {
                        setSelectedPathId(path.id);
                        setIsUnitModalOpen(true);
                      }}
                    >
                      <Plus size={14} className="mr-1" /> Add Unit
                    </Button>
                  </div>
                </div>
              </CardHeader>

              {isExpanded && (
                <CardContent className="pt-4 space-y-4">
                  {path.units.length === 0 ? (
                    <div className="text-center py-6 text-muted-foreground text-sm">
                      No learning units defined yet. Click "Add Unit" to create chapters.
                    </div>
                  ) : (
                    path.units.map((unit) => {
                      const isUnitExp = expandedUnits[unit.id] ?? true;
                      return (
                        <div key={unit.id} className="border rounded-lg p-4 bg-background space-y-3">
                          <div className="flex items-center justify-between">
                            <div
                              className="flex items-center gap-2 cursor-pointer"
                              onClick={() =>
                                setExpandedUnits((prev) => ({
                                  ...prev,
                                  [unit.id]: !isUnitExp,
                                }))
                              }
                            >
                              {isUnitExp ? <ChevronDown size={16} /> : <ChevronRight size={16} />}
                              <span className="font-semibold text-sm">{unit.title}</span>
                              <span className="text-xs text-muted-foreground">({unit.lessons.length} lessons)</span>
                            </div>
                            <Button
                              variant="ghost"
                              size="sm"
                              className="text-xs"
                              onClick={() => {
                                setSelectedUnitId(unit.id);
                                setIsLessonModalOpen(true);
                              }}
                            >
                              <Plus size={12} className="mr-1" /> Add Lesson / Quiz
                            </Button>
                          </div>

                          {isUnitExp && (
                            <div className="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-3 gap-3 pt-2">
                              {unit.lessons.map((lesson) => (
                                <div
                                  key={lesson.id}
                                  className="p-3 rounded-md border bg-muted/20 hover:bg-muted/40 transition-colors flex flex-col justify-between"
                                >
                                  <div>
                                    <div className="flex items-center justify-between mb-1">
                                      <span className="text-xs font-semibold px-2 py-0.5 rounded bg-primary/10 text-primary">
                                        {lesson.type}
                                      </span>
                                      <span className="text-xs font-medium text-amber-600 flex items-center gap-1">
                                        <Award size={12} /> {lesson.xpReward} XP
                                      </span>
                                    </div>
                                    <h4 className="font-medium text-sm mt-1">{lesson.title}</h4>
                                    <p className="text-xs text-muted-foreground line-clamp-2 mt-1">
                                      {lesson.summary}
                                    </p>
                                  </div>
                                </div>
                              ))}
                            </div>
                          )}
                        </div>
                      );
                    })
                  )}
                </CardContent>
              )}
            </Card>
          );
        })}
      </div>

      {/* Path Modal */}
      <Modal isOpen={isPathModalOpen} onClose={() => setIsPathModalOpen(false)} title="Create Learning Path">
        <div className="space-y-4">
          <div>
            <label className="text-xs font-medium">Path Title</label>
            <Input value={pathTitle} onChange={(e) => setPathTitle(e.target.value)} placeholder="e.g. Behavioral Economics" />
          </div>
          <div>
            <label className="text-xs font-medium">Description</label>
            <Input value={pathDesc} onChange={(e) => setPathDesc(e.target.value)} placeholder="Short curriculum summary" />
          </div>
          <div>
            <label className="text-xs font-medium">Difficulty Level</label>
            <select
              value={pathDifficulty}
              onChange={(e) => setPathDifficulty(e.target.value)}
              className="w-full h-10 px-3 rounded-md border bg-background text-sm"
            >
              <option value="BEGINNER">Beginner</option>
              <option value="INTERMEDIATE">Intermediate</option>
              <option value="ADVANCED">Advanced</option>
            </select>
          </div>
          <div className="flex justify-end gap-2 pt-2">
            <Button variant="outline" onClick={() => setIsPathModalOpen(false)}>Cancel</Button>
            <Button onClick={handleCreatePath}>Create Path</Button>
          </div>
        </div>
      </Modal>

      {/* Unit Modal */}
      <Modal isOpen={isUnitModalOpen} onClose={() => setIsUnitModalOpen(false)} title="Add Unit / Chapter">
        <div className="space-y-4">
          <div>
            <label className="text-xs font-medium">Unit Title</label>
            <Input value={unitTitle} onChange={(e) => setUnitTitle(e.target.value)} placeholder="e.g. Unit 2: Supply, Demand & Prices" />
          </div>
          <div>
            <label className="text-xs font-medium">Description</label>
            <Input value={unitDesc} onChange={(e) => setUnitDesc(e.target.value)} placeholder="What concepts this unit covers" />
          </div>
          <div className="flex justify-end gap-2 pt-2">
            <Button variant="outline" onClick={() => setIsUnitModalOpen(false)}>Cancel</Button>
            <Button onClick={handleCreateUnit}>Add Unit</Button>
          </div>
        </div>
      </Modal>

      {/* Lesson Modal */}
      <Modal isOpen={isLessonModalOpen} onClose={() => setIsLessonModalOpen(false)} title="Add Lesson or Quiz Checkpoint">
        <div className="space-y-4">
          <div>
            <label className="text-xs font-medium">Lesson Title</label>
            <Input value={lessonTitle} onChange={(e) => setLessonTitle(e.target.value)} placeholder="e.g. The Velocity of Money" />
          </div>
          <div>
            <label className="text-xs font-medium">Lesson Type</label>
            <select
              value={lessonType}
              onChange={(e) => setLessonType(e.target.value)}
              className="w-full h-10 px-3 rounded-md border bg-background text-sm"
            >
              <option value="LESSON">Interactive Lesson</option>
              <option value="QUIZ">Quiz Checkpoint</option>
              <option value="CHALLENGE">Mini Challenge</option>
            </select>
          </div>
          <div>
            <label className="text-xs font-medium">Summary</label>
            <Input value={lessonSummary} onChange={(e) => setLessonSummary(e.target.value)} placeholder="One-line explanation" />
          </div>
          <div>
            <label className="text-xs font-medium">Lesson Content / Prompt</label>
            <textarea
              value={lessonContent}
              onChange={(e) => setLessonContent(e.target.value)}
              rows={4}
              className="w-full p-3 rounded-md border bg-background text-sm"
              placeholder="Educational explanation or scenario question..."
            />
          </div>
          <div>
            <label className="text-xs font-medium">XP Reward</label>
            <Input
              type="number"
              value={String(lessonXp)}
              onChange={(e) => setLessonXp(Number(e.target.value))}
            />
          </div>
          <div className="flex justify-end gap-2 pt-2">
            <Button variant="outline" onClick={() => setIsLessonModalOpen(false)}>Cancel</Button>
            <Button onClick={handleCreateLesson}>Save Lesson</Button>
          </div>
        </div>
      </Modal>
    </div>
  );
}

export default EducationManagement;
