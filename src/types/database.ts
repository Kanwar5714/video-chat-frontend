export type Json =
  | string
  | number
  | boolean
  | null
  | { [key: string]: Json | undefined }
  | Json[];

export type College = {
  id: string;
  name: string;
  slug: string;
  email_domain: string;
  is_active: boolean;
  created_at: string;
};

export type Profile = {
  id: string;
  college_id: string;
  full_name: string;
  department: string | null;
  academic_year: string | null;
  avatar_url: string | null;
  bio: string | null;
  interests: string[];
  skills: string[];
  social_links: Record<string, string>;
  is_discoverable: boolean;
  profile_completed: boolean;
  created_at: string;
  updated_at: string;
};

export type ProfileUpdate = Partial<
  Pick<
    Profile,
    | "full_name"
    | "department"
    | "academic_year"
    | "avatar_url"
    | "bio"
    | "interests"
    | "skills"
    | "social_links"
    | "is_discoverable"
    | "profile_completed"
  >
>;

export type Database = {
  public: {
    Tables: {
      colleges: {
        Row: College;
        Insert: Omit<College, "id" | "created_at" | "is_active"> & {
          id?: string;
          created_at?: string;
          is_active?: boolean;
        };
        Update: Partial<College>;
        Relationships: [];
      };
      profiles: {
        Row: Profile;
        Insert: {
          id: string;
          college_id: string;
          full_name?: string;
          department?: string | null;
          academic_year?: string | null;
          avatar_url?: string | null;
          bio?: string | null;
          interests?: string[];
          skills?: string[];
          social_links?: Record<string, string>;
          is_discoverable?: boolean;
          profile_completed?: boolean;
        };
        Update: ProfileUpdate & { college_id?: string };
        Relationships: [
          {
            foreignKeyName: "profiles_college_id_fkey";
            columns: ["college_id"];
            isOneToOne: false;
            referencedRelation: "colleges";
            referencedColumns: ["id"];
          },
        ];
      };
    };
  };
};
